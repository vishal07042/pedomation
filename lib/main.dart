import 'package:flutter/material.dart';
import 'dart:async';

import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'settings.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';

const String webhookUrlwhenWalking =
    'https://trigger.macrodroid.com/4934a789-3d87-4cc1-902e-f1863b66ed3d/walk';

const String webhookUrlWhenStopped =
    'https://trigger.macrodroid.com/4934a789-3d87-4cc1-902e-f1863b66ed3d/stop';

String formatDate(DateTime d) {
  return d.toString().substring(0, 19);
}

// Scheduling callbacks moved to scheduler.dart

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AndroidAlarmManager.initialize();
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  late Stream<StepCount> _stepCountStream;
  late Stream<PedestrianStatus> _pedestrianStatusStream;
  String _status = '?', _steps = '?';
  Timer? _stoppedTimer;
  DateTime? _lastWebhookAt;
  bool _isForeground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    initPlatformState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stoppedTimer?.cancel();
    // Best-effort: if app is being disposed (killed), send stopped webhook
    _triggerWebhook(webhookUrlWhenStopped);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Track foreground/background state for toasts
    if (state == AppLifecycleState.resumed) {
      _isForeground = true;
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _isForeground = false;
    }

    // Only act on kill/termination path; do nothing on background
    if (state == AppLifecycleState.detached) {
      _triggerWebhook(webhookUrlWhenStopped);
    }
  }

  void onStepCount(StepCount event) {
    print(event);
    setState(() {
      _steps = event.steps.toString();
    });
  }

  void onPedestrianStatusChanged(PedestrianStatus event) {
    print(event);
    final prevStatus = _status;
    setState(() {
      _status = event.status;
    });

    // Persist status and timestamp for accessibility service logic
    () async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('lastStatus', _status);
        await prefs.setInt(
          'lastStatusAt',
          DateTime.now().millisecondsSinceEpoch,
        );
        
        // Track walking session start time
        if (event.status == 'walking' && prevStatus != 'walking') {
          await prefs.setInt(
            'walkingStartedAt',
            DateTime.now().millisecondsSinceEpoch,
          );
        }
        
        // Reset back button restriction when user starts walking again
        if (event.status == 'walking') {
          await prefs.setBool('backButtonRestricted', false);
        }
      } catch (_) {}
    }();

    if (event.status == 'walking') {
      _stoppedTimer?.cancel();
      _stoppedTimer = null;
      // Fire walking webhook on every resume (transition from non-walking to walking)
      if (prevStatus != 'walking') {
        _triggerWebhook(webhookUrlwhenWalking);
      }
      return;
    }

    if (event.status == 'stopped') {
      _stoppedTimer?.cancel();
      _stoppedTimer = Timer(const Duration(seconds: 20), () async {
        if (!mounted) return;
        if (_status == 'stopped') {
          await _triggerWebhook(webhookUrlWhenStopped);
        }
      });
    }
  }

  void onPedestrianStatusError(error) {
    print('onPedestrianStatusError: $error');
    setState(() {
      _status = 'Pedestrian Status not available';
    });
    print(_status);
  }

  void onStepCountError(error) {
    print('onStepCountError: $error');
    setState(() {
      _steps = 'Step Count not available';
    });
  }

  Future<bool> _checkActivityRecognitionPermission() async {
    bool granted = await Permission.activityRecognition.isGranted;

    if (!granted) {
      granted =
          await Permission.activityRecognition.request() ==
          PermissionStatus.granted;
    }

    return granted;
  }

  Future<void> initPlatformState() async {
    bool granted = await _checkActivityRecognitionPermission();
    if (!granted) {
      // tell user, the app will not work
    }

    _pedestrianStatusStream = Pedometer.pedestrianStatusStream;
    (_pedestrianStatusStream.listen(
      onPedestrianStatusChanged,
    )).onError(onPedestrianStatusError);

    _stepCountStream = Pedometer.stepCountStream;
    _stepCountStream.listen(onStepCount).onError(onStepCountError);

    if (!mounted) return;
  }

  void _showToast(String message) {
    if (!_isForeground) return;
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 1,
      fontSize: 12.0,
    );
  }

  Future<void> _triggerWebhook(String url) async {
    try {
      final now = DateTime.now();
      if (_lastWebhookAt != null &&
          now.difference(_lastWebhookAt!).inSeconds < 2) {
        return;
      }
      _lastWebhookAt = now;

      final res = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      debugPrint(
        'Webhook(${url.endsWith('/walk') ? 'walk' : 'stop'}) status: ${res.statusCode}',
      );

      _showToast(
        url.endsWith('/walk') ? 'Walk webhook sent' : 'Stop webhook sent',
      );
    } catch (e) {
      debugPrint('Webhook error: $e');
      _showToast('Webhook error');
    }
  }

  // Closing logic is handled in accessibility.dart using saved status/timestamps.

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      routes: {
        '/': (rootCtx) => Scaffold(
          appBar: AppBar(
            title: const Text('Pedometer Home'),
            actions: [
              Builder(
                builder: (ctx) => IconButton(
                  onPressed: () {
                    Navigator.of(ctx).push(
                      MaterialPageRoute(builder: (_) => const SettingsPage()),
                    );
                  },
                  icon: const Icon(Icons.settings),
                ),
              ),
            ],
          ),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Text('Steps Taken', style: TextStyle(fontSize: 30)),
                Text(_steps, style: const TextStyle(fontSize: 60)),
                const Divider(height: 100, thickness: 0, color: Colors.white),
                const Text('Pedestrian Status', style: TextStyle(fontSize: 30)),
                Icon(
                  _status == 'walking'
                      ? Icons.directions_walk
                      : _status == 'stopped'
                      ? Icons.accessibility_new
                      : Icons.error,
                  size: 100,
                ),
                Center(
                  child: Text(
                    _status,
                    style: _status == 'walking' || _status == 'stopped'
                        ? const TextStyle(fontSize: 30)
                        : const TextStyle(fontSize: 20, color: Colors.red),
                  ),
                ),
              ],
            ),
          ),
        ),
        '/settings': (_) => const SettingsPage(),
      },
    );
  }
}
