# Multiple Schedule System Documentation

## Overview

The pedometer app now supports multiple schedules, allowing users to create different app restriction schedules for different times of the day. Each schedule can have its own:

- **Name**: Custom identifier for the schedule
- **Time Range**: Start and end times when the schedule is active
- **Selected Apps**: Specific apps that are restricted during this schedule
- **Enable/Disable**: Toggle individual schedules on/off

## Key Features

### 1. **Multiple Time-Based Schedules**
- Users can create unlimited schedules
- Each schedule operates independently
- Supports overnight schedules (e.g., 10 PM to 6 AM)
- Real-time schedule evaluation every minute

### 2. **Per-Schedule App Selection**
- Each schedule has its own list of restricted apps
- Same app can be in multiple schedules
- When multiple schedules overlap, all apps from active schedules are restricted

### 3. **15-Second Walking Requirement**
- Maintains the core walking requirement feature
- User must walk for 15+ seconds before back button becomes functional
- After back button use, restriction applies until user walks again
- Applies to all apps in currently active schedules

### 4. **Schedule Management UI**
- Dedicated Schedule Management page
- Easy schedule creation, editing, and deletion
- Visual time range display
- App count indicator per schedule
- Enable/disable toggles

## How It Works

### 1. **Schedule Activation**
The system continuously evaluates which schedules should be active based on:
- Current time of day
- Schedule time ranges
- Schedule enabled status

### 2. **App Restriction Logic**
When the accessibility service detects app usage:
1. Check if any schedules are currently active
2. Get all apps from active schedules
3. If current app is in the active app list, apply walking restrictions
4. Show blocking overlay if user hasn't walked enough

### 3. **Data Storage**
- Schedules stored as JSON in SharedPreferences
- Schedule data includes: id, name, times, apps, enabled status
- Active apps and schedule status cached for performance

## Implementation Details

### New Files Added:
- `lib/schedule_model.dart` - Data model for AppSchedule
- `lib/schedule_management.dart` - UI for managing schedules
- `lib/scheduler.dart` - Updated background scheduler system

### Modified Files:
- `lib/settings.dart` - Simplified to link to schedule management
- `lib/accessibility.dart` - Updated to work with multiple schedules
- `lib/main.dart` - Maintains walking tracking functionality

### Key Classes:

#### **AppSchedule**
```dart
class AppSchedule {
  final String id;
  final String name;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final List<String> selectedApps;
  final bool isEnabled;
  
  // Methods for JSON conversion and time checking
}
```

#### **ScheduleManagementPage**
- Main interface for schedule management
- List view of all schedules
- Add/edit/delete functionality

#### **ScheduleEditPage**
- Detailed schedule editing interface
- Time picker integration
- App selection with checkboxes

## Migration from Old System

The new system replaces the old single schedule approach:

**Old System:**
- Single time range (start/end time)
- Global app selection
- Simple enable/disable

**New System:**
- Multiple named schedules
- Per-schedule time ranges and app selection
- Individual schedule enable/disable

The accessibility service and walking tracking remain fully compatible and functional.

## Usage Instructions

1. **Creating Schedules:**
   - Go to Settings → Manage Schedules
   - Tap + to add new schedule
   - Set name, time range, and select apps
   - Save schedule

2. **Managing Schedules:**
   - View all schedules in list format
   - Toggle schedules on/off with switches
   - Edit by tapping on schedule
   - Delete via menu options

3. **Schedule Overlap:**
   - Multiple schedules can be active simultaneously
   - All apps from active schedules are restricted
   - Overlapping schedules combine their app lists

## Benefits

- **Flexibility**: Different restrictions for different times
- **Granular Control**: Specific apps for specific situations
- **User-Friendly**: Intuitive management interface
- **Scalable**: Unlimited schedule creation
- **Backward Compatible**: Maintains all existing walking features