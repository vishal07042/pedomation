# Troubleshooting Guide

## Windows Build Error: Symlink Support

If you see the error:
```
Building with plugins requires symlink support.
Please enable Developer Mode in your system settings.
```

**Solution:** Enable Developer Mode on Windows:

1. **Method 1 - Using Settings (Recommended):**
   - Press `Windows + I` to open Settings
   - Go to **Privacy & Security** → **For developers**
   - Toggle **Developer Mode** to **On**
   - Accept any warnings/prompts
   - Restart your computer if prompted

2. **Method 2 - Using Command:**
   - Press `Windows + R`
   - Type: `ms-settings:developers` and press Enter
   - Toggle **Developer Mode** to **On**

3. **After enabling:**
   - Close all terminal windows
   - Restart your IDE/editor
   - Try building again: `flutter build apk`

**Why this is needed:** Flutter plugins use symlinks (symbolic links) to reference shared code. Windows requires Developer Mode to create symlinks without administrator privileges.

---

## Tasker Plugin Recognition Issues

If Tasker is not recognizing your plugin, follow these steps:

## 1. Verify Plugin Installation

- Make sure you've built and installed the app on your device
- The app must be installed (not just compiled)

## 2. Restart Tasker

After installing the plugin:
1. Force close Tasker completely
2. Restart Tasker
3. Tasker scans for plugins on startup

## 3. Check Tasker Plugin Settings

1. Open Tasker
2. Go to **Menu** → **Preferences** → **Misc** → **Plugin**
3. Make sure plugins are enabled

## 4. Verify Manifest Configuration

The plugin should have these activities registered:

**Action Plugin:**
- Activity: `PedometerEditActivity`
- Intent: `com.twofortyfouram.locale.intent.action.EDIT_SETTING`
- Must have `android:exported="true"`

**Event Plugin:**
- Activity: `ActivityConfigPedometerEvent`
- Intent: `net.dinglisch.android.tasker.ACTION_EDIT_EVENT`
- Must have `android:exported="true"`

## 5. Check Android Package Visibility

On Android 11+, you may need to explicitly query for the plugin:
- Tasker should handle this automatically, but ensure Tasker has necessary permissions

## 6. Verify Library Dependency

Check that the Tasker Plugin Library is correctly added:
- Version: `0.4.10`
- Should be in `android/app/build.gradle.kts`

## 7. Rebuild and Reinstall

1. Clean build: `flutter clean`
2. Rebuild: `flutter build apk`
3. Uninstall old version
4. Install new APK
5. Restart device (sometimes needed for plugin discovery)

## 8. Check Logs

If still not working, check:
1. **Tasker Run Log**: Menu → More → Run Log
2. **Android Logcat**: Filter for "Tasker" or "Pedometer"
3. Look for errors during plugin discovery

## 9. Manual Verification

Test if the activities are accessible:
```bash
# Check if action plugin is registered
adb shell pm query-activities -a com.twofortyfouram.locale.intent.action.EDIT_SETTING

# Check if event plugin is registered  
adb shell pm query-activities -a net.dinglisch.android.tasker.ACTION_EDIT_EVENT
```

## 10. Common Issues

- **Plugin not appearing**: Usually requires Tasker restart or device reboot
- **Permission errors**: Ensure FOREGROUND_SERVICE permission is in manifest
- **Class not found**: Make sure all Kotlin files are compiled and included in APK
- **Icon missing**: Ensure `@mipmap/ic_launcher` exists in resources

## Expected Behavior

Once working, you should see:
- **Action**: "Pedometer" in Tasker's Action list (Plugin category)
- **Event**: "Pedometer Event" in Tasker's Event list (Plugin category)

