# Tasker Plugin Integration for Pedometer App

This Flutter pedometer app has been converted into a full Tasker plugin following the official [Tasker Plugin Library](https://tasker.joaoapps.com/pluginslibrary.html) patterns. It provides walking status and step count data to Tasker.

## Features

- **Tasker Action Plugin**: Get current step count and walking status on demand
- **Tasker Event Plugin**: Automatically receive events when walking status or step count changes
- **Real-time Updates**: Automatically updates Tasker with two data points:
  1. **Walking Status** (walking/stopped)
  2. **Steps Taken** (current step count)

## How to Use in Tasker

### As an Action Plugin

1. Open Tasker
2. Create a new Task or edit an existing one
3. Add Action → Plugin → **Pedometer**
4. Configure the action:
   - **Steps**: Variable will receive the current step count
   - **Status**: Variable will receive the walking status ("walking" or "stopped")
5. The action will return the current pedometer data

### As an Event Plugin

1. Open Tasker
2. Create a new Profile
3. Add Event → Plugin → **Pedometer Event**
4. Configure the event:
   - **Steps**: Variable will receive the step count when event fires
   - **Status**: Variable will receive the walking status when event fires
5. Link this event to a Task that will run when pedometer data changes

## Variables Available in Tasker

When using the plugin, Tasker will have access to:

- `%steps` - Current number of steps taken
- `%status` - Current walking status ("walking" or "stopped")

## Technical Implementation

### Components

Following the [official Tasker Plugin Library documentation](https://tasker.joaoapps.com/pluginslibrary.html):

1. **PedometerTaskerData**: Data class with `@TaskerInputRoot` annotation containing:
   - `steps`: Current step count
   - `status`: Walking status (walking/stopped)

2. **Action Plugin Components**:
   - **PedometerEditActivity**: Configuration activity for the action plugin
   - **PedometerActionHelper**: Helper class extending `TaskerPluginConfigHelper`
   - **PedometerActionRunner**: Runner extending `TaskerPluginRunnerAction` that returns current data

3. **Event Plugin Components**:
   - **ActivityConfigPedometerEvent**: Configuration activity for the event plugin
   - **PedometerEventHelper**: Helper class extending `TaskerPluginConfigHelperEventNoOutputOrInputOrUpdate`
   - **PedometerEventRunner**: Runner extending `TaskerPluginRunnerConditionEventNoOutputOrInputOrUpdate`
   - **PedometerEventReceiver**: Broadcast receiver that triggers events

### Data Flow

1. Flutter app tracks steps and walking status using the `pedometer` package
2. When data changes, Flutter calls the Method Channel (`com.pedomation/tasker`)
3. MainActivity receives the data and:
   - Saves it to SharedPreferences (for Action plugin queries)
   - Triggers Tasker event using `triggerPedometerEvent()` extension function
4. Tasker receives updates via:
   - **Action Plugin**: Returns `%steps` and `%status` variables when queried
   - **Event Plugin**: Automatically triggers profiles when data changes

### Building the App

1. Ensure you have Flutter SDK installed
2. Run `flutter pub get` to install dependencies
3. Build the app: `flutter build apk` or `flutter build appbundle`
4. Install the APK on your Android device
5. Grant activity recognition permissions when prompted
6. The plugin will appear in Tasker automatically

## Permissions

The app requires:
- `ACTIVITY_RECOGNITION` - To track steps and walking status

## Notes

- The plugin requires Tasker to be installed on your device
- Walking status changes are sent to Tasker immediately when detected
- Step count is updated continuously as steps are detected
- The app must be running (foreground or background) for data to be available to Tasker

