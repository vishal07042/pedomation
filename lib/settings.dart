import 'package:flutter/material.dart';
import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_accessibility_service/flutter_accessibility_service.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'scheduler.dart';
import 'schedule_management.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _secondsController = TextEditingController();
  bool _accessGranted = false;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final seconds = prefs.getInt('stopDurationSeconds') ?? 20;
    final granted =
        await FlutterAccessibilityService.isAccessibilityPermissionEnabled();

    setState(() {
      _secondsController.text = seconds.toString();
      _accessGranted = granted;
    });
  }



  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final seconds = int.tryParse(_secondsController.text.trim());
    if (seconds == null || seconds <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid seconds value')),
      );
      return;
    }
    await prefs.setInt('stopDurationSeconds', seconds);
    
    // Initialize the new schedule system
    await initializeScheduleSystem();
    
    // Force an immediate schedule update to ensure current schedules are active
    await updateActiveSchedules();
    
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Settings saved and schedule system initialized')));
  }



  Future<void> _requestAccessibility() async {
    await FlutterAccessibilityService.requestAccessibilityPermission();
    final granted =
        await FlutterAccessibilityService.isAccessibilityPermissionEnabled();
    if (!mounted) return;
    setState(() => _accessGranted = granted);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            onPressed: _save,
            icon: const Icon(Icons.save),
            tooltip: 'Save',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _secondsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Seconds not walking before closing',
                    hintText: 'e.g. 20',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(onPressed: _save, child: const Text('Start')),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  _accessGranted
                      ? 'Accessibility permission: Granted'
                      : 'Accessibility permission: Not granted',
                ),
              ),
              TextButton(
                onPressed: _requestAccessibility,
                child: const Text('Grant'),
              ),
            ],
          ),
          const Divider(height: 32),
          
          // Schedule Management Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Schedule Management',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Create multiple schedules with different apps and time ranges',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => const ScheduleManagementPage(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.schedule),
                      label: const Text('Manage Schedules'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await updateActiveSchedules();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Debug: Schedule update triggered - check logs')),
                        );
                      },
                      icon: const Icon(Icons.bug_report),
                      label: const Text('Debug: Update Schedules'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.schedule),
            label: const Text('Save & Apply'),
          ),
        ],
      ),
    );
  }
}
