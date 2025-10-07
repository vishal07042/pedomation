import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'schedule_model.dart';

@pragma('vm:entry-point')
Future<void> scheduleUpdateCallback() async {
  await _updateActiveSchedules();
  // Schedule next update in 1 minute to check for schedule changes
  final next = DateTime.now().add(const Duration(minutes: 1));
  await AndroidAlarmManager.oneShotAt(
    next,
    1003,
    scheduleUpdateCallback,
    exact: true,
    wakeup: false,
    rescheduleOnReboot: true,
    allowWhileIdle: true,
  );
}

// Make this function public so it can be called from settings
Future<void> updateActiveSchedules() async {
  await _updateActiveSchedules();
}

Future<void> _updateActiveSchedules() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final schedulesJson = prefs.getStringList('appSchedules') ?? [];
    
    print('DEBUG: Updating active schedules...');
    print('DEBUG: Found ${schedulesJson.length} saved schedules');
    
    final schedules = schedulesJson
        .map((json) => AppSchedule.fromJson(jsonDecode(json)))
        .toList();

    final now = DateTime.now();
    print('DEBUG: Current time: $now');
    
    for (final schedule in schedules) {
      print('DEBUG: Schedule "${schedule.name}" (${schedule.timeRangeText}) - enabled: ${schedule.isEnabled}, active: ${schedule.isActiveAt(now)}');
      if (schedule.isEnabled && schedule.isActiveAt(now)) {
        print('DEBUG: Schedule "${schedule.name}" has ${schedule.selectedApps.length} apps: ${schedule.selectedApps}');
      }
    }
    
    final activeSchedules = schedules.where((schedule) => schedule.isActiveAt(now)).toList();
    print('DEBUG: ${activeSchedules.length} schedules are currently active');
    
    // Get all apps that should be restricted right now
    final activeApps = <String>{};
    for (final schedule in activeSchedules) {
      activeApps.addAll(schedule.selectedApps);
    }
    
    print('DEBUG: Total active apps from all schedules: ${activeApps.toList()}');
    
    // Save currently active apps and schedule status
    await prefs.setStringList('currentlyActiveApps', activeApps.toList());
    await prefs.setBool('hasActiveSchedules', activeSchedules.isNotEmpty);
    
    // Store current active schedule names for debugging
    final activeScheduleNames = activeSchedules.map((s) => s.name).toList();
    await prefs.setStringList('currentActiveScheduleNames', activeScheduleNames);
    
    print('DEBUG: Saved hasActiveSchedules: ${activeSchedules.isNotEmpty}');
    print('DEBUG: Saved currentlyActiveApps: ${activeApps.toList()}');
    print('DEBUG: Active schedule names: $activeScheduleNames');
    
  } catch (e) {
    print('Error updating active schedules: $e');
  }
}

// Legacy callbacks for backward compatibility
@pragma('vm:entry-point')
Future<void> scheduleStartCallback() async {
  // This is now handled by scheduleUpdateCallback
  await _updateActiveSchedules();
}

@pragma('vm:entry-point')
Future<void> scheduleEndCallback() async {
  // This is now handled by scheduleUpdateCallback
  await _updateActiveSchedules();
}

Future<void> initializeScheduleSystem() async {
  // Cancel old alarms
  await AndroidAlarmManager.cancel(1001);
  await AndroidAlarmManager.cancel(1002);
  
  // Start the new schedule update system
  await scheduleUpdateCallback();
}

DateTime _nextOccurrenceFromInts(int hour, int minute, {int addDays = 0}) {
  final now = DateTime.now();
  final candidate = DateTime(now.year, now.month, now.day, hour, minute);
  if (addDays > 0) {
    return candidate.add(Duration(days: addDays));
  }
  return candidate.isAfter(now)
      ? candidate
      : candidate.add(const Duration(days: 1));
}
