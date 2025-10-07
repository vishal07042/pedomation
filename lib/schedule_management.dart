import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';
import 'package:installed_apps/app_info.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'schedule_model.dart';

class ScheduleManagementPage extends StatefulWidget {
  const ScheduleManagementPage({super.key});

  @override
  State<ScheduleManagementPage> createState() => _ScheduleManagementPageState();
}

class _ScheduleManagementPageState extends State<ScheduleManagementPage> {
  List<AppSchedule> _schedules = [];
  List<AppInfo> _allApps = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await _loadApps();
    await _loadSchedules();
  }

  Future<void> _loadApps() async {
    try {
      final apps = await InstalledApps.getInstalledApps(
        true, // excludeSystemApps
        false, // withIcon
        '', // no packageNamePrefix filter
      );
      setState(() {
        _allApps = apps..sort((a, b) => a.name.compareTo(b.name));
      });
    } catch (e) {
      print('Error loading apps: $e');
    }
  }

  Future<void> _loadSchedules() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final schedulesJson = prefs.getStringList('appSchedules') ?? [];
      setState(() {
        _schedules = schedulesJson
            .map((json) => AppSchedule.fromJson(jsonDecode(json)))
            .toList();
      });
    } catch (e) {
      print('Error loading schedules: $e');
    }
  }

  Future<void> _saveSchedules() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final schedulesJson = _schedules
          .map((schedule) => jsonEncode(schedule.toJson()))
          .toList();
      await prefs.setStringList('appSchedules', schedulesJson);
    } catch (e) {
      print('Error saving schedules: $e');
    }
  }

  void _addNewSchedule() {
    final newSchedule = AppSchedule(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: 'Schedule ${_schedules.length + 1}',
      startTime: const TimeOfDay(hour: 9, minute: 0),
      endTime: const TimeOfDay(hour: 17, minute: 0),
      selectedApps: [],
    );

    setState(() {
      _schedules.add(newSchedule);
    });
    _saveSchedules();
  }

  void _editSchedule(int index) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ScheduleEditPage(
          schedule: _schedules[index],
          allApps: _allApps,
          onSaved: (updatedSchedule) {
            setState(() {
              _schedules[index] = updatedSchedule;
            });
            _saveSchedules();
          },
        ),
      ),
    );
  }

  void _deleteSchedule(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Schedule'),
        content: Text('Are you sure you want to delete "${_schedules[index].name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _schedules.removeAt(index);
              });
              _saveSchedules();
              Navigator.of(context).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _toggleSchedule(int index, bool enabled) {
    setState(() {
      _schedules[index] = _schedules[index].copyWith(isEnabled: enabled);
    });
    _saveSchedules();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule Management'),
        actions: [
          IconButton(
            onPressed: _addNewSchedule,
            icon: const Icon(Icons.add),
            tooltip: 'Add Schedule',
          ),
        ],
      ),
      body: _schedules.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.schedule, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No schedules created yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tap + to create your first schedule',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _schedules.length,
              itemBuilder: (context, index) {
                final schedule = _schedules[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: Switch(
                      value: schedule.isEnabled,
                      onChanged: (value) => _toggleSchedule(index, value),
                    ),
                    title: Text(
                      schedule.name,
                      style: TextStyle(
                        color: schedule.isEnabled ? null : Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          schedule.timeRangeText,
                          style: TextStyle(
                            color: schedule.isEnabled ? null : Colors.grey,
                          ),
                        ),
                        Text(
                          '${schedule.selectedApps.length} apps selected',
                          style: TextStyle(
                            color: schedule.isEnabled ? Colors.blue : Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    trailing: PopupMenuButton(
                      onSelected: (value) {
                        if (value == 'edit') {
                          _editSchedule(index);
                        } else if (value == 'delete') {
                          _deleteSchedule(index);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: ListTile(
                            leading: Icon(Icons.edit),
                            title: Text('Edit'),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: ListTile(
                            leading: Icon(Icons.delete, color: Colors.red),
                            title: Text('Delete', style: TextStyle(color: Colors.red)),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                    onTap: () => _editSchedule(index),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addNewSchedule,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class ScheduleEditPage extends StatefulWidget {
  final AppSchedule schedule;
  final List<AppInfo> allApps;
  final Function(AppSchedule) onSaved;

  const ScheduleEditPage({
    super.key,
    required this.schedule,
    required this.allApps,
    required this.onSaved,
  });

  @override
  State<ScheduleEditPage> createState() => _ScheduleEditPageState();
}

class _ScheduleEditPageState extends State<ScheduleEditPage> {
  late TextEditingController _nameController;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late Set<String> _selectedApps;
  late bool _isEnabled;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.schedule.name);
    _startTime = widget.schedule.startTime;
    _endTime = widget.schedule.endTime;
    _selectedApps = widget.schedule.selectedApps.toSet();
    _isEnabled = widget.schedule.isEnabled;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked != null) {
      setState(() => _startTime = picked);
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime,
    );
    if (picked != null) {
      setState(() => _endTime = picked);
    }
  }

  void _save() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a schedule name')),
      );
      return;
    }

    final updatedSchedule = widget.schedule.copyWith(
      name: _nameController.text.trim(),
      startTime: _startTime,
      endTime: _endTime,
      selectedApps: _selectedApps.toList(),
      isEnabled: _isEnabled,
    );

    widget.onSaved(updatedSchedule);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Schedule'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Schedule Name
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Schedule Name',
              hintText: 'e.g., Work Hours, Study Time',
            ),
          ),
          const SizedBox(height: 24),

          // Enable/Disable
          SwitchListTile(
            title: const Text('Enable this schedule'),
            value: _isEnabled,
            onChanged: (value) => setState(() => _isEnabled = value),
          ),
          const SizedBox(height: 16),

          // Time Range
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Active Time Range',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ListTile(
                          title: const Text('Start Time'),
                          subtitle: Text(_startTime.format(context)),
                          trailing: const Icon(Icons.access_time),
                          onTap: _pickStartTime,
                        ),
                      ),
                      Expanded(
                        child: ListTile(
                          title: const Text('End Time'),
                          subtitle: Text(_endTime.format(context)),
                          trailing: const Icon(Icons.access_time),
                          onTap: _pickEndTime,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // App Selection
          const Text(
            'Select Apps for this Schedule',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            '${_selectedApps.length} apps selected',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),

          // Apps List
          ...widget.allApps.map((app) {
            final isSelected = _selectedApps.contains(app.packageName);
            return CheckboxListTile(
              value: isSelected,
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    _selectedApps.add(app.packageName);
                  } else {
                    _selectedApps.remove(app.packageName);
                  }
                });
              },
              title: Text(app.name),
              subtitle: Text(app.packageName),
              secondary: const Icon(Icons.apps),
            );
          }),
          const SizedBox(height: 80), // Space for floating action button
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _save,
        label: const Text('Save Schedule'),
        icon: const Icon(Icons.save),
      ),
    );
  }
}