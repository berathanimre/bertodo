import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:bertodo/models/reflection_mood.dart';
import 'package:bertodo/services/settings_service.dart';
import 'package:flutter/material.dart';

class ManageReflectionTagsScreen extends StatefulWidget {
  const ManageReflectionTagsScreen({super.key});

  @override
  State<ManageReflectionTagsScreen> createState() =>
      _ManageReflectionTagsScreenState();
}

class _ManageReflectionTagsScreenState
    extends State<ManageReflectionTagsScreen> {
  final TextEditingController _moodNameController = TextEditingController();
  Color _selectedColor = Colors.blue;
  List<ReflectionMood> _moods = [];

  @override
  void initState() {
    super.initState();
    _loadMoods();
  }

  Future<void> _loadMoods() async {
    final loadedMoods = await SettingsService().getReflectionMoods();
    setState(() {
      _moods = loadedMoods;
    });
  }

  Future<void> _saveMoods() async {
    await SettingsService().saveReflectionMoods(_moods);
  }

  void _addMood() {
    final newMoodName = _moodNameController.text.trim();
    if (newMoodName.isNotEmpty &&
        !_moods.any((mood) => mood.name == newMoodName)) {
      setState(() {
        _moods.add(ReflectionMood(name: newMoodName, color: _selectedColor));
        _moodNameController.clear();
      });
      _saveMoods();
    }
  }

  void _deleteMood(ReflectionMood moodToDelete) {
    setState(() {
      _moods.removeWhere((mood) => mood.name == moodToDelete.name);
    });
    _saveMoods();
  }

  void _editMood(ReflectionMood originalMood) {
    _moodNameController.text = originalMood.name;
    _selectedColor = originalMood.color;
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Edit Mood'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _moodNameController,
                  decoration: const InputDecoration(labelText: 'Mood Name'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Color:'),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () async {
                        // Simple color picker for now
                        final newColor = await showDialog<Color>(
                          context: context,
                          builder:
                              (context) => AlertDialog(
                                title: const Text('Select Color'),
                                content: SingleChildScrollView(
                                  child: BlockPicker(
                                    pickerColor: _selectedColor,
                                    onColorChanged: (color) {
                                      setState(() {
                                        _selectedColor = color;
                                      });
                                    },
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed:
                                        () => Navigator.pop(
                                          context,
                                          _selectedColor,
                                        ),
                                    child: const Text('Select'),
                                  ),
                                ],
                              ),
                        );
                        if (newColor != null) {
                          setState(() {
                            _selectedColor = newColor;
                          });
                        }
                      },
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: _selectedColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black54),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _moodNameController.clear();
                  _selectedColor = Colors.blue; // Reset color
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    final updatedMood = originalMood.copyWith(
                      name: _moodNameController.text.trim(),
                      color: _selectedColor,
                    );
                    final index = _moods.indexOf(originalMood);
                    if (index != -1) {
                      _moods[index] = updatedMood;
                    }
                  });
                  _saveMoods();
                  Navigator.pop(context);
                  _moodNameController.clear();
                  _selectedColor = Colors.blue; // Reset color
                },
                child: const Text('Save'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Reflection Tags')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _moodNameController,
              decoration: const InputDecoration(
                labelText: 'New Mood Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Select Color:'),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () async {
                    final newColor = await showDialog<Color>(
                      context: context,
                      builder:
                          (context) => AlertDialog(
                            title: const Text('Select Color'),
                            content: SingleChildScrollView(
                              child: BlockPicker(
                                pickerColor: _selectedColor,
                                onColorChanged: (color) {
                                  setState(() {
                                    _selectedColor = color;
                                  });
                                },
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed:
                                    () =>
                                        Navigator.pop(context, _selectedColor),
                                child: const Text('Select'),
                              ),
                            ],
                          ),
                    );
                    if (newColor != null) {
                      setState(() {
                        _selectedColor = newColor;
                      });
                    }
                  },
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: _selectedColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black54),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: _addMood,
                  child: const Text('Add Mood'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ListView.builder(
                itemCount: _moods.length,
                itemBuilder: (context, index) {
                  final mood = _moods[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8.0),
                    child: ListTile(
                      leading: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: mood.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      title: Text(mood.name),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () => _editMood(mood),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () => _deleteMood(mood),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
