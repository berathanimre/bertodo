import 'package:bertodo/models/reflection.dart';
import 'package:bertodo/models/task_completion.dart';
import 'package:bertodo/models/task_display_item.dart';
import 'package:bertodo/services/database_service.dart';
import 'package:bertodo/models/reflection_mood.dart';
import 'package:bertodo/services/settings_service.dart';
import 'package:flutter/material.dart';

class ReflectionScreen extends StatefulWidget {
  final TaskDisplayItem taskItem;

  const ReflectionScreen({super.key, required this.taskItem});

  @override
  State<ReflectionScreen> createState() => _ReflectionScreenState();
}

class _ReflectionScreenState extends State<ReflectionScreen>
    with TickerProviderStateMixin {
  final _reflectionController = TextEditingController();
  Reflection? _oneOffReflection;
  TaskCompletion? _recurringCompletion;
  List<ReflectionMood> _reflectionMoods = [];
  List<String> _selectedTags = [];
  bool _isLoading = false;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _loadReflection();
    _loadReflectionMoods();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _reflectionController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadReflectionMoods() async {
    final moods = await SettingsService().getReflectionMoods();
    if (mounted) {
      setState(() {
        _reflectionMoods = moods;
      });
    }
  }

  Future<void> _loadReflection() async {
    final dbService = DatabaseService();
    if (widget.taskItem.taskType == TaskType.oneOff) {
      final reflection = await dbService.getReflectionByTaskId(
        widget.taskItem.oneOffTask!.id!,
      );
      if (reflection != null) {
        setState(() {
          _oneOffReflection = reflection;
          _reflectionController.text = reflection.reflection ?? '';
          _parseExistingReflectionForTags(_reflectionController.text);
        });
      }
    } else if (widget.taskItem.taskType == TaskType.recurring) {
      final completions = await dbService.getTaskCompletionsForDate(
        widget.taskItem.recurringTask!.id!,
        widget.taskItem.displayDate,
      );
      if (completions.isNotEmpty) {
        setState(() {
          _recurringCompletion = completions.first;
          _reflectionController.text = _recurringCompletion!.reflection ?? '';
          _parseExistingReflectionForTags(_reflectionController.text);
        });
      }
    }
  }

  void _parseExistingReflectionForTags(String reflectionText) {
    for (final mood in _reflectionMoods) {
      if (reflectionText.contains('#' + mood.name)) {
        _selectedTags.add(mood.name);
      }
    }
  }

  void _toggleTag(String tagName) {
    setState(() {
      if (_selectedTags.contains(tagName)) {
        _selectedTags.remove(tagName);
        // Remove tag from text
        final currentText = _reflectionController.text;
        final newText =
            currentText
                .replaceAll('#$tagName', '')
                .replaceAll('  ', ' ')
                .trim();
        _reflectionController.text = newText;
      } else {
        _selectedTags.add(tagName);
        // Add tag to text
        final currentText = _reflectionController.text;
        final newText =
            currentText.isEmpty ? '#$tagName' : '$currentText #$tagName';
        _reflectionController.text = newText;
      }
      _reflectionController.selection = TextSelection.fromPosition(
        TextPosition(offset: _reflectionController.text.length),
      );
    });
  }

  Future<void> _saveReflection() async {
    setState(() => _isLoading = true);

    try {
      final dbService = DatabaseService();
      String reflectionContent = _reflectionController.text.trim();

      // Ensure selected tags are in the reflection content
      for (final tag in _selectedTags) {
        if (!reflectionContent.contains('#$tag')) {
          reflectionContent += ' #$tag';
        }
      }

      final reflectionText =
          reflectionContent.isEmpty ? null : reflectionContent;

      if (widget.taskItem.taskType == TaskType.oneOff) {
        final reflection = Reflection(
          id: _oneOffReflection?.id,
          taskId: widget.taskItem.oneOffTask!.id!,
          reflection: reflectionText,
          createdAt: _oneOffReflection?.createdAt ?? DateTime.now(),
        );
        if (_oneOffReflection == null) {
          await dbService.insertReflection(reflection);
        } else {
          await dbService.updateReflection(reflection);
        }
      } else if (widget.taskItem.taskType == TaskType.recurring) {
        if (_recurringCompletion != null) {
          await dbService.updateTaskCompletion(
            _recurringCompletion!.copyWith(reflection: reflectionText),
          );
        } else {
          final newCompletion = TaskCompletion(
            recurringTaskId: widget.taskItem.recurringTask!.id!,
            completionDate: widget.taskItem.displayDate,
            reflection: reflectionText,
          );
          await dbService.insertTaskCompletion(newCompletion);
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reflection saved successfully!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving reflection: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Reflection',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton.icon(
            onPressed: _isLoading ? null : _saveReflection,
            icon:
                _isLoading
                    ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.green[300]!
                              : Colors.green[600]!,
                        ),
                      ),
                    )
                    : const Icon(Icons.check_rounded, size: 18),
            label: Text(_isLoading ? 'Saving...' : 'Save'),
            style: TextButton.styleFrom(
              foregroundColor:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.green[300]
                      : Colors.green[600],
            ),
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Compact task info
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.blue[900]?.withOpacity(0.15)
                          : Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? Colors.blue[700]!.withOpacity(0.3)
                            : Colors.blue[200]!,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.task_alt_rounded,
                      color:
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.blue[300]
                              : Colors.blue[600],
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.taskItem.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color:
                                  Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.blue[100]
                                      : Colors.blue[800],
                            ),
                          ),
                          if (widget.taskItem.description?.isNotEmpty == true)
                            Text(
                              widget.taskItem.description!,
                              style: TextStyle(
                                fontSize: 11,
                                color:
                                    Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? Colors.blue[200]
                                        : Colors.blue[600],
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green[500]?.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 12,
                            color: Colors.green[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Done',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.green[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Compact reflection input
              Text(
                'How did it go?',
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
              TextField(
                controller: _reflectionController,
                decoration: InputDecoration(
                  hintText:
                      'Share your thoughts, feelings, or what you learned...',
                  hintStyle: const TextStyle(fontSize: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.grey[800]?.withOpacity(0.3)
                          : Colors.grey[50],
                  contentPadding: const EdgeInsets.all(12),
                ),
                maxLines: 4,
                style: const TextStyle(fontSize: 13),
              ),

              const SizedBox(height: 16),

              // Compact mood tags
              if (_reflectionMoods.isNotEmpty) ...[
                Text(
                  'Add Tags:',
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
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children:
                      _reflectionMoods.map((mood) {
                        final isSelected = _selectedTags.contains(mood.name);
                        return GestureDetector(
                          onTap: () => _toggleTag(mood.name),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  isSelected
                                      ? mood.color.withOpacity(0.2)
                                      : (Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.grey[800]?.withOpacity(0.3)
                                          : Colors.grey[100]),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color:
                                    isSelected
                                        ? mood.color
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
                                    color: mood.color,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  mood.name,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight:
                                        isSelected
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                    color:
                                        isSelected
                                            ? mood.color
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
                                    size: 10,
                                    color: mood.color,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                ),
                const SizedBox(height: 16),
              ],

              // Compact save button
              SizedBox(
                width: double.infinity,
                height: 36,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveReflection,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        Theme.of(context).brightness == Brightness.dark
                            ? Colors.green[700]
                            : Colors.green[600],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Save Reflection',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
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
