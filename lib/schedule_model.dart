import 'package:flutter/material.dart';

class AppSchedule {
  final String id;
  final String name;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final List<String> selectedApps;
  final bool isEnabled;

  AppSchedule({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    required this.selectedApps,
    this.isEnabled = true,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'startHour': startTime.hour,
      'startMinute': startTime.minute,
      'endHour': endTime.hour,
      'endMinute': endTime.minute,
      'selectedApps': selectedApps,
      'isEnabled': isEnabled,
    };
  }

  factory AppSchedule.fromJson(Map<String, dynamic> json) {
    return AppSchedule(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      startTime: TimeOfDay(
        hour: json['startHour'] ?? 0,
        minute: json['startMinute'] ?? 0,
      ),
      endTime: TimeOfDay(
        hour: json['endHour'] ?? 0,
        minute: json['endMinute'] ?? 0,
      ),
      selectedApps: List<String>.from(json['selectedApps'] ?? []),
      isEnabled: json['isEnabled'] ?? true,
    );
  }

  AppSchedule copyWith({
    String? id,
    String? name,
    TimeOfDay? startTime,
    TimeOfDay? endTime,
    List<String>? selectedApps,
    bool? isEnabled,
  }) {
    return AppSchedule(
      id: id ?? this.id,
      name: name ?? this.name,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      selectedApps: selectedApps ?? this.selectedApps,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  bool isActiveAt(DateTime dateTime) {
    if (!isEnabled) return false;
    
    final now = TimeOfDay.fromDateTime(dateTime);
    final nowMinutes = now.hour * 60 + now.minute;
    final startMinutes = startTime.hour * 60 + startTime.minute;
    final endMinutes = endTime.hour * 60 + endTime.minute;

    if (startMinutes <= endMinutes) {
      // Same day schedule (e.g., 9:00 AM to 5:00 PM)
      return nowMinutes >= startMinutes && nowMinutes <= endMinutes;
    } else {
      // Overnight schedule (e.g., 10:00 PM to 6:00 AM)
      return nowMinutes >= startMinutes || nowMinutes <= endMinutes;
    }
  }

  String get timeRangeText {
    final startHours = startTime.hour.toString().padLeft(2, '0');
    final startMinutes = startTime.minute.toString().padLeft(2, '0');
    final endHours = endTime.hour.toString().padLeft(2, '0');
    final endMinutes = endTime.minute.toString().padLeft(2, '0');
    return '$startHours:$startMinutes - $endHours:$endMinutes';
  }
}

extension TimeOfDayExtension on TimeOfDay {
  String format(BuildContext? context) {
    if (context != null) {
      return this.format(context);
    }
    final hours = hour.toString().padLeft(2, '0');
    final minutes = minute.toString().padLeft(2, '0');
    return '$hours:$minutes';
  }
}