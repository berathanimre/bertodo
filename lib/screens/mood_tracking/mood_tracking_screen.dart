import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:bertodo/models/mood_entry.dart';
import 'package:bertodo/services/database_service.dart';
import 'package:bertodo/models/mood_option.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'dart:convert';

class MoodTrackingScreen extends StatefulWidget {
  const MoodTrackingScreen({super.key});

  @override
  State<MoodTrackingScreen> createState() => _MoodTrackingScreenState();
}

class _MoodTrackingScreenState extends State<MoodTrackingScreen>
    with TickerProviderStateMixin {
  List<MoodOption> _moodOptions = [
    MoodOption(name: 'Happy', colorValue: Colors.green.value),
    MoodOption(name: 'Sad', colorValue: Colors.blue.value),
    MoodOption(name: 'Neutral', colorValue: Colors.grey.value),
    MoodOption(name: 'Anxious', colorValue: Colors.orange.value),
    MoodOption(name: 'Energetic', colorValue: Colors.purple.value),
    MoodOption(name: 'Calm', colorValue: Colors.lightGreen.value),
    MoodOption(name: 'Stressed', colorValue: Colors.red.value),
    MoodOption(name: 'Excited', colorValue: Colors.yellow.value),
    MoodOption(name: 'Tired', colorValue: Colors.brown.value),
    MoodOption(name: 'Angry', colorValue: Colors.deepOrange.value),
  ];

  Set<String> _selectedMoods = {};
  MoodEntry? _lastMoodEntryData;
  String _lastMoodEntryDisplay = 'No mood recorded yet.';
  final TextEditingController _textEntryController = TextEditingController();

  static const String _customMoodsKey = 'customMoodOptions';
  final DatabaseService _dbService = DatabaseService();

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _loadLastMood();
    _loadCustomMoodOptions();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _textEntryController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadLastMood() async {
    _lastMoodEntryData = await _dbService.getLatestMoodEntry();
    _updateLastMoodEntryDisplay();
  }

  Future<void> _saveMoodEntry(MoodEntry entry) async {
    await _dbService.insertMoodEntry(entry);
    _lastMoodEntryData = entry;
    _updateLastMoodEntryDisplay();

    _pulseController.forward().then((_) {
      _pulseController.reverse();
    });
  }

  Future<void> _clearLastMood() async {
    await _dbService.deleteLatestMoodEntry();
    await _loadLastMood();
  }

  void _updateLastMoodEntryDisplay() {
    if (_lastMoodEntryData == null) {
      _lastMoodEntryDisplay = 'No mood recorded yet.';
    } else {
      final moodString = _lastMoodEntryData!.moods;
      final timestamp = _lastMoodEntryData!.timestamp;
      final formattedTime = _formatTimeAgo(timestamp);
      String textEntry = _lastMoodEntryData!.textEntry ?? '';
      if (textEntry.isNotEmpty) {
        textEntry = ' - "$textEntry"';
      }
      _lastMoodEntryDisplay = '$moodString$textEntry ($formattedTime)';
    }
    setState(() {});
  }

  String _formatTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 120) {
      final minutes = difference.inMinutes;
      return '$minutes min ago';
    } else if (difference.inHours < 24) {
      final hours = difference.inHours;
      return '${hours}h ago';
    } else {
      return DateFormat('MMM d').format(timestamp);
    }
  }

  Future<void> _loadCustomMoodOptions() async {
    final prefs = await SharedPreferences.getInstance();
    final customMoodsJson = prefs.getStringList(_customMoodsKey);
    if (customMoodsJson != null) {
      setState(() {
        _moodOptions =
            customMoodsJson
                .map((jsonString) => MoodOption.fromMap(jsonDecode(jsonString)))
                .toList();
      });
    }
  }

  Future<void> _saveCustomMoodOptions() async {
    final prefs = await SharedPreferences.getInstance();
    final customMoodsJson =
        _moodOptions.map((option) => jsonEncode(option.toMap())).toList();
    await prefs.setStringList(_customMoodsKey, customMoodsJson);
  }

  void _addMoodOption(String name, Color color) {
    if (name.trim().isNotEmpty &&
        !_moodOptions.any((option) => option.name == name.trim())) {
      setState(() {
        _moodOptions.add(
          MoodOption(name: name.trim(), colorValue: color.value),
        );
      });
      _saveCustomMoodOptions();
    }
  }

  void _removeMoodOption(String name) {
    setState(() {
      _moodOptions.removeWhere((option) => option.name == name);
      _selectedMoods.remove(name);
    });
    _saveCustomMoodOptions();
  }

  void _toggleMoodSelection(String moodName) {
    setState(() {
      if (_selectedMoods.contains(moodName)) {
        _selectedMoods.remove(moodName);
      } else {
        _selectedMoods.add(moodName);
      }
    });
  }

  void _trackMood() async {
    if (_selectedMoods.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select at least one mood.'),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final moodString = _selectedMoods.join(', ');
    final newMoodEntry = MoodEntry(
      moods: moodString,
      timestamp: DateTime.now(),
      textEntry:
          _textEntryController.text.trim().isEmpty
              ? null
              : _textEntryController.text.trim(),
    );
    await _saveMoodEntry(newMoodEntry);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Mood recorded: $moodString'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
    setState(() {
      _selectedMoods.clear();
      _textEntryController.clear();
    });
  }

  void _deleteLastMood() async {
    await _clearLastMood();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Last mood entry deleted.'),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _showManageMoodsDialog() async {
    TextEditingController newMoodNameController = TextEditingController();
    Color pickerColor = Colors.blue;

    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Manage Moods',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: newMoodNameController,
                      decoration: InputDecoration(
                        labelText: 'New mood name',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.add_rounded),
                          onPressed: () {
                            _addMoodOption(
                              newMoodNameController.text,
                              pickerColor,
                            );
                            newMoodNameController.clear();
                            setDialogState(() {});
                          },
                        ),
                      ),
                      onSubmitted: (value) {
                        _addMoodOption(value, pickerColor);
                        newMoodNameController.clear();
                        setDialogState(() {});
                      },
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              title: const Text('Select a color'),
                              content: SingleChildScrollView(
                                child: ColorPicker(
                                  pickerColor: pickerColor,
                                  onColorChanged: (color) {
                                    setDialogState(() {
                                      pickerColor = color;
                                    });
                                  },
                                  enableAlpha: false,
                                  labelTypes: const [],
                                ),
                              ),
                              actions: <Widget>[
                                ElevatedButton(
                                  child: const Text('Select'),
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                  },
                                ),
                              ],
                            );
                          },
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Text('Color: '),
                            const SizedBox(width: 12),
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: pickerColor,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(color: Colors.grey.shade400),
                              ),
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Current Moods:',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 200.0,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child:
                          _moodOptions.isEmpty
                              ? const Center(child: Text('No moods added yet'))
                              : ListView.builder(
                                itemCount: _moodOptions.length,
                                itemBuilder: (context, index) {
                                  final moodOption = _moodOptions[index];
                                  return ListTile(
                                    title: Text(moodOption.name),
                                    leading: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: Color(moodOption.colorValue),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                      ),
                                      onPressed: () {
                                        setDialogState(() {
                                          _removeMoodOption(moodOption.name);
                                        });
                                      },
                                    ),
                                  );
                                },
                              ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: const Text('Cancel'),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                ElevatedButton(
                  child: const Text('Save'),
                  onPressed: () {
                    setState(() {
                      _selectedMoods.removeWhere(
                        (moodName) =>
                            !_moodOptions.any(
                              (option) => option.name == moodName,
                            ),
                      );
                    });
                    Navigator.of(context).pop();
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Mood Tracking',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        backgroundColor:
            Theme.of(context).appBarTheme.backgroundColor ??
            (Theme.of(context).brightness == Brightness.dark
                ? Colors.grey[900]
                : Colors.white),
        foregroundColor:
            Theme.of(context).appBarTheme.foregroundColor ??
            (Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.grey[800]),
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            onPressed: _showManageMoodsDialog,
            tooltip: 'Manage Moods',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tiny last mood entry
            if (_lastMoodEntryData != null)
              ScaleTransition(
                scale: _pulseAnimation,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? Colors.green[900]?.withOpacity(0.15)
                            : Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color:
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.green[700]!.withOpacity(0.3)
                              : Colors.green[200]!,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.history_rounded,
                        color:
                            Theme.of(context).brightness == Brightness.dark
                                ? Colors.green[400]
                                : Colors.green[600],
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _lastMoodEntryDisplay,
                          style: TextStyle(
                            fontSize: 11,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? Colors.green[200]
                                    : Colors.green[800],
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _deleteLastMood,
                        child: Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.red[400],
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey[800]?.withOpacity(0.3)
                          : Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'No mood recorded yet - track your first mood below',
                  style: TextStyle(
                    fontSize: 11,
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? Colors.grey[400]
                            : Colors.grey[600],
                  ),
                ),
              ),

            const SizedBox(height: 12),

            // Compact note input
            TextField(
              controller: _textEntryController,
              decoration: InputDecoration(
                hintText: 'Add a note (optional)',
                hintStyle: const TextStyle(fontSize: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor:
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[800]?.withOpacity(0.3)
                        : Colors.grey[50],
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              maxLines: 2,
              style: const TextStyle(fontSize: 13),
            ),

            const SizedBox(height: 12),

            // How are you feeling label
            Text(
              'How are you feeling?',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color:
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[300]
                        : Colors.grey[700],
              ),
            ),

            const SizedBox(height: 8),

            // Ultra compact mood chips
            Wrap(
              spacing: 6.0,
              runSpacing: 6.0,
              children:
                  _moodOptions.map((moodOption) {
                    final isSelected = _selectedMoods.contains(moodOption.name);
                    return GestureDetector(
                      onTap: () => _toggleMoodSelection(moodOption.name),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isSelected
                                  ? Color(
                                    moodOption.colorValue,
                                  ).withOpacity(0.2)
                                  : (Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.grey[800]?.withOpacity(0.3)
                                      : Colors.grey[100]),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                isSelected
                                    ? Color(moodOption.colorValue)
                                    : (Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.grey[600]!
                                        : Colors.grey[300]!),
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: Color(moodOption.colorValue),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              moodOption.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight:
                                    isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                color:
                                    isSelected
                                        ? Color(moodOption.colorValue)
                                        : (Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.grey[300]
                                            : Colors.grey[700]),
                              ),
                            ),
                            if (isSelected) ...[
                              const SizedBox(width: 2),
                              Icon(
                                Icons.check,
                                size: 12,
                                color: Color(moodOption.colorValue),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }).toList(),
            ),

            const SizedBox(height: 16),

            // Compact save button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _trackMood,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.blue[700]
                          : Colors.blue[600],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
