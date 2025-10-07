import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_accessibility_service/accessibility_event.dart';
import 'package:flutter_accessibility_service/config/overlay_config.dart';
import 'package:flutter_accessibility_service/config/overlay_gravity.dart';
import 'package:flutter_accessibility_service/constants.dart';
import 'package:flutter_accessibility_service/flutter_accessibility_service.dart';

// Example overlay import removed; define a local overlay widget instead

import 'package:collection/collection.dart';
import 'package:shared_preferences/shared_preferences.dart';

@pragma("vm:entry-point")
void accessibilityOverlay() {
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: BlockingOverlay(),
    ),
  );
}

class BlockingOverlay extends StatelessWidget {
  const BlockingOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black54,
      body: Center(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'Please walk for at least 15 seconds to continue using the app.',
            style: TextStyle(color: Colors.white, fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  StreamSubscription<AccessibilityEvent>? _subscription;
  List<AccessibilityEvent?> events = [];
  DateTime eventDateTime = DateTime.now();
  bool foundSearchField = false;
  bool setText = false;
  bool clickFirstSearch = false;

  @override
  void initState() {
    super.initState();
  }

  void handleAccessibilityStream() {
    foundSearchField = false;
    setText = false;
    if (_subscription?.isPaused ?? false) {
      _subscription?.resume();
      return;
    }
    _subscription = FlutterAccessibilityService.accessStream.listen((
      event,
    ) async {
      setState(() {
        events.add(event);
      });
      handleOverlay(event);
      await _maybeBackOutSelectedApps(event);
      await _handleBlockingOverlayForSelected(event);
    });
  }

  void handleOverlay(AccessibilityEvent event) async {
    if (event.packageName!.contains('youtube')) {
      log('$event');
    }
    if (event.packageName!.contains('youtube') ||
        ((event.nodeId != null &&
                event.nodeId!.contains('com.google.android.youtube'))) &&
            event.isFocused!) {
      eventDateTime = event.eventTime!;
      await FlutterAccessibilityService.showOverlayWindow(
        const OverlayConfig().copyWith(
          height: 800,
          width: 800,
          gravity: OverlayGravity.bottomRight,
          clickableThrough: false,
        ),
      );
    } else if (eventDateTime.difference(event.eventTime!).inSeconds.abs() > 2 ||
        (event.eventType == EventType.typeWindowStateChanged &&
            !event.isFocused!)) {
      await FlutterAccessibilityService.hideOverlayWindow();
    }
  }

  void automateWikipedia(AccessibilityEvent event) async {
    if (!event.packageName!.contains('wikipedia')) return;
    log('$event');
    final searchIt = [...event.subNodes!, event].firstWhereOrNull(
      (element) => element.text == 'Search Wikipedia' && element.isClickable!,
    );
    log("Searchable Field: $searchIt");
    if (searchIt != null) {
      await doAction(searchIt, NodeAction.actionClick);
      final editField = [...event.subNodes!, event].firstWhereOrNull(
        (element) => element.text == 'Search Wikipedia' && element.isEditable!,
      );
      if (editField != null) {
        await doAction(editField, NodeAction.actionSetText, "Lionel Messi");
      }
      final item = [
        ...event.subNodes!,
        event,
      ].firstWhereOrNull((element) => element.text == 'Messi–Ronaldo rivalry');
      if (item != null) {
        await doAction(item, NodeAction.actionSelect);
      }
    }
  }

  Future<bool> doAction(
    AccessibilityEvent node,
    NodeAction action, [
    dynamic argument,
  ]) async {
    return await FlutterAccessibilityService.performAction(
      node,
      action,
      argument,
    );
  }

  void automateScroll(AccessibilityEvent node) async {
    if (!node.packageName!.contains('youtube')) return;
    log("$node");
    if (node.isFocused!) {
      final scrollableNode = findScrollableNode(node);
      log('$scrollableNode', name: 'SCROLLABLE- XX');
      if (scrollableNode != null) {
        await FlutterAccessibilityService.performAction(
          node,
          NodeAction.actionScrollForward,
        );
      }
    }
  }

  Future<void> _maybeBackOutSelectedApps(AccessibilityEvent event) async {
    try {
      if (event.packageName == null || event.packageName!.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      
      // Check if any schedules are currently active
      final hasActiveSchedules = prefs.getBool('hasActiveSchedules') ?? false;
      log('DEBUG: Checking package ${event.packageName} - hasActiveSchedules: $hasActiveSchedules');
      if (!hasActiveSchedules) {
        log('DEBUG: No active schedules found');
        return;
      }
      
      // Get currently active apps from all active schedules
      final activeApps = prefs.getStringList('currentlyActiveApps') ?? <String>[];
      log('DEBUG: Currently active apps: $activeApps');
      if (activeApps.isEmpty) {
        log('DEBUG: No active apps found in schedules');
        return;
      }
      
      if (!activeApps.contains(event.packageName)) {
        log('DEBUG: Package ${event.packageName} not in active apps list');
        return;
      }

      log('DEBUG: Package ${event.packageName} is in active restriction list - checking walking status');

      final lastStatus = prefs.getString('lastStatus');
      final lastAtMs = prefs.getInt('lastStatusAt') ?? 0;
      final seconds = prefs.getInt('stopDurationSeconds') ?? 20;
      
      log('DEBUG: Walking status: $lastStatus, Last status at: $lastAtMs, Stop duration: $seconds seconds');
      
      // Check if back button is currently restricted
      final backButtonRestricted = prefs.getBool('backButtonRestricted') ?? false;
      log('DEBUG: Back button restricted: $backButtonRestricted');
      if (backButtonRestricted) {
        // If restricted, only allow back press if user is walking
        if (lastStatus != 'walking') {
          log('DEBUG: Back button restricted and user not walking - blocking access');
          return;
        }
        // User started walking again, remove restriction
        await prefs.setBool('backButtonRestricted', false);
        log('DEBUG: User walking again - removing back button restriction');
      }
      
      // Check if user has been walking for more than 15 seconds before allowing back press
      if (lastStatus == 'walking') {
        final walkingStartedAt = prefs.getInt('walkingStartedAt') ?? 0;
        final walkingDuration = DateTime.now().millisecondsSinceEpoch - walkingStartedAt;
        log('DEBUG: Walking duration: ${walkingDuration}ms (need 15000ms)');
        if (walkingDuration < 15000) { // Less than 15 seconds
          log('DEBUG: User hasn\'t walked long enough - blocking back press');
          return; // Don't allow back press yet
        }
      }
      
      if (lastStatus != 'stopped') {
        log('DEBUG: User status is not stopped ($lastStatus) - no back press needed');
        return;
      }
      
      final elapsed = DateTime.now().millisecondsSinceEpoch - lastAtMs;
      if (elapsed < seconds * 1000) {
        log('DEBUG: User hasn\'t been stopped long enough - elapsed: ${elapsed}ms, need: ${seconds * 1000}ms');
        return;
      }

      // Cooldown to avoid repeated back presses
      final lastBackAt = prefs.getInt('lastBackAt') ?? 0;
      if (DateTime.now().millisecondsSinceEpoch - lastBackAt < 3000) {
        log('DEBUG: Back press cooldown active');
        return;
      }

      log('DEBUG: Executing back press to close app: ${event.packageName}');

      // Perform global back to close or leave the app
      await FlutterAccessibilityService.performGlobalAction(
        GlobalAction.globalActionBack,
      );
      await prefs.setInt('lastBackAt', DateTime.now().millisecondsSinceEpoch);
      
      // Set restriction flag after back press
      await prefs.setBool('backButtonRestricted', true);
      
      log('DEBUG: Back press executed and restriction flag set');
    } catch (e) {
      log('maybeBackOutSelectedApps error: $e');
    }
  }

  // _inScheduleWindow no longer used; keeping behavior via scheduleActive flag

  Future<void> _handleBlockingOverlayForSelected(
    AccessibilityEvent event,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      log('DEBUG: Checking overlay for package: ${event.packageName}');
      
      // Check if any schedules are currently active
      final hasActiveSchedules = prefs.getBool('hasActiveSchedules') ?? false;
      if (!hasActiveSchedules) {
        await FlutterAccessibilityService.hideOverlayWindow();
        log('DEBUG: No active schedules - hiding overlay');
        return;
      }
      
      // Get currently active apps from all active schedules
      final activeApps = prefs.getStringList('currentlyActiveApps') ?? <String>[];
      if (event.packageName == null || !activeApps.contains(event.packageName)) {
        await FlutterAccessibilityService.hideOverlayWindow();
        log('DEBUG: Package not in active apps or null - hiding overlay');
        return;
      }

      log('DEBUG: Package ${event.packageName} is in active restriction list - checking overlay conditions');

      final lastStatus = prefs.getString('lastStatus');
      final lastAtMs = prefs.getInt('lastStatusAt') ?? 0;
      final seconds = prefs.getInt('stopDurationSeconds') ?? 20;
      final elapsed = DateTime.now().millisecondsSinceEpoch - lastAtMs;
      final backButtonRestricted = prefs.getBool('backButtonRestricted') ?? false;

      // Show overlay if:
      // 1. User has been stopped for the configured duration, OR
      // 2. Back button is restricted (waiting for user to walk for 15+ seconds)
      bool shouldShowOverlay = false;
      
      if (lastStatus == 'stopped' && elapsed >= seconds * 1000) {
        shouldShowOverlay = true;
        log('DEBUG: Should show overlay: User stopped long enough');
      } else if (backButtonRestricted && lastStatus != 'walking') {
        shouldShowOverlay = true;
        log('DEBUG: Should show overlay: Back button restricted and not walking');
      } else if (lastStatus == 'walking') {
        final walkingStartedAt = prefs.getInt('walkingStartedAt') ?? 0;
        final walkingDuration = DateTime.now().millisecondsSinceEpoch - walkingStartedAt;
        if (walkingDuration < 15000 && backButtonRestricted) {
          shouldShowOverlay = true;
          log('DEBUG: Should show overlay: Walking but not long enough with restriction');
        }
      }

      log('DEBUG: Overlay decision: shouldShow=$shouldShowOverlay, isFocused=${event.isFocused}, lastStatus=$lastStatus');

      if (shouldShowOverlay && (event.isFocused ?? false)) {
        log('DEBUG: Showing blocking overlay');
        await FlutterAccessibilityService.showOverlayWindow(
          const OverlayConfig().copyWith(
            height: 400,
            width: 400,
            gravity: OverlayGravity.bottomRight,
            clickableThrough: false,
          ),
        );
      } else {
        await FlutterAccessibilityService.hideOverlayWindow();
        log('DEBUG: Hiding overlay');
      }
    } catch (e) {
      log('handleBlockingOverlayForSelected error: $e');
    }
  }

  AccessibilityEvent? findScrollableNode(AccessibilityEvent rootNode) {
    if (rootNode.isScrollable! &&
        rootNode.actions!.contains(NodeAction.actionScrollForward)) {
      return rootNode;
    }
    if (rootNode.subNodes!.isEmpty) return null;
    for (int i = 0; i < rootNode.subNodes!.length; i++) {
      final childNode = rootNode.subNodes![i];
      final scrollableChild = findScrollableNode(childNode);
      if (scrollableChild != null) {
        return scrollableChild;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Plugin example app')),
        body: Center(
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () async {
                        await FlutterAccessibilityService.requestAccessibilityPermission();
                      },
                      child: const Text("Request Permission"),
                    ),
                    const SizedBox(height: 20.0),
                    TextButton(
                      onPressed: () async {
                        final bool res =
                            await FlutterAccessibilityService.isAccessibilityPermissionEnabled();
                        log("Is enabled: $res");
                      },
                      child: const Text("Check Permission"),
                    ),
                    const SizedBox(height: 20.0),
                    TextButton(
                      onPressed: handleAccessibilityStream,
                      child: const Text("Start Stream"),
                    ),
                    const SizedBox(height: 20.0),
                    TextButton(
                      onPressed: () {
                        _subscription?.cancel();
                      },
                      child: const Text("Stop Stream"),
                    ),
                    TextButton(
                      onPressed: () async {
                        await FlutterAccessibilityService.performGlobalAction(
                          GlobalAction.globalActionTakeScreenshot,
                        );
                      },
                      child: const Text("Take ScreenShot"),
                    ),
                    TextButton(
                      onPressed: () async {
                        final list =
                            await FlutterAccessibilityService.getSystemActions();
                        log('$list');
                      },
                      child: const Text("List GlobalActions"),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          events.clear();
                        });
                      },
                      child: const Text("Clear List"),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: events.length,
                  itemBuilder: (_, index) => ListTile(
                    title: Text(events[index]!.packageName!),
                    subtitle: Text(
                      (events[index]!.subNodes ?? [])
                              .map((e) => e.actions)
                              .expand((element) => element!)
                              .contains(NodeAction.actionClick)
                          ? 'Have Action to click'
                          : '',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
