import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter/services.dart';

import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:platform/platform.dart';

String formatDate(DateTime d) {
  return d.toString().substring(0, 19);
}

void main() {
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
  bool _isForeground = true;
  static const MethodChannel _taskerChannel = MethodChannel(
    'com.pedomation/tasker',
  );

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
    // Best-effort: if app is being disposed (killed), send stopped intent
    _sendWalkingIntent(false);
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
      _sendWalkingIntent(false);
    }
  }

  void onStepCount(StepCount event) {
    print(event);
    setState(() {
      _steps = event.steps.toString();
    });
    // Update Tasker with new step count
    _updateTaskerData();
  }

  void onPedestrianStatusChanged(PedestrianStatus event) {
    print(event);
    setState(() {
      _status = event.status;
    });

    // Update Tasker with status change
    _updateTaskerData();

    if (event.status == 'walking') {
      _stoppedTimer?.cancel();
      _stoppedTimer = null;
      // Send walking intent immediately when user starts walking
      _sendWalkingIntent(true); // Send walking intent
      return;
    }

    if (event.status == 'stopped') {
      _stoppedTimer?.cancel();
      // Send stopped intent after 15 seconds
      _stoppedTimer = Timer(const Duration(seconds: 15), () async {
        if (!mounted) return;
        if (_status == 'stopped') {
          await _sendWalkingIntent(false); // Send stopped intent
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

  Future<void> _sendWalkingIntent(bool isWalking) async {
    // Send Android intent
    if (const LocalPlatform().isAndroid) {
      if (isWalking) {
        // Intent for when user starts walking
        final walkIntent = AndroidIntent(
          action: 'com.pedomation.WALKING_STARTED',
          type: 'text/plain',
          arguments: <String, dynamic>{
            'android.intent.extra.TEXT': 'walking',
            'status': 'walking',
          },
        );
        await walkIntent.launch();
      } else {
        // Intent for when user stops walking
        final stopIntent = AndroidIntent(
          action: 'com.pedomation.WALKING_STOPPED',
          type: 'text/plain',
          arguments: <String, dynamic>{
            'android.intent.extra.TEXT': 'stopped',
            'status': 'stopped',
          },
        );
        await stopIntent.launch();
      }
    }
  }

  Future<void> _sendStepsIntent() async {
    // Send Android intent with current step count
    if (const LocalPlatform().isAndroid) {
      final stepsIntent = AndroidIntent(
        action: 'com.pedomation.STEPS_UPDATE',
        type: 'text/plain',
        arguments: <String, dynamic>{
          'android.intent.extra.TEXT': _steps,
          'steps': _steps,
        },
      );
      await stepsIntent.launch();

      _showToast('Steps intent sent: $_steps');
    }
    // Also update Tasker
    _updateTaskerData();
  }

  Future<void> _updateTaskerData() async {
    // Update Tasker with current pedometer data via Method Channel
    if (const LocalPlatform().isAndroid) {
      try {
        await _taskerChannel.invokeMethod('updatePedometerData', {
          'steps': _steps,
          'status': _status,
        });
        print('Tasker updated - Steps: $_steps, Status: $_status');
      } catch (e) {
        print('Error updating Tasker: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Pedometer Example'),
          actions: <Widget>[
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        SettingsPage(onSendSteps: _sendStepsIntent),
                  ),
                );
              },
            ),
          ],
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text('Steps Taken', style: TextStyle(fontSize: 30)),
              Text(_steps, style: TextStyle(fontSize: 60)),
              Divider(height: 100, thickness: 0, color: Colors.white),
              Text('Pedestrian Status', style: TextStyle(fontSize: 30)),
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
                      ? TextStyle(fontSize: 30)
                      : TextStyle(fontSize: 20, color: Colors.red),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  final Future<void> Function() onSendSteps;

  const SettingsPage({Key? key, required this.onSendSteps}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              ElevatedButton(
                onPressed: onSendSteps,
                child: const Text(
                  'Send Steps Intent',
                  style: TextStyle(fontSize: 20),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Tap the button above to send the current step count via Android intent',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
