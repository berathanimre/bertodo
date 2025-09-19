import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/not_to_do_provider.dart';
import 'package:bertodo/models/not_to_do.dart';

class AddNotToDoScreen extends StatefulWidget {
  final NotToDo? notToDo;

  AddNotToDoScreen({this.notToDo});

  @override
  _AddNotToDoScreenState createState() => _AddNotToDoScreenState();
}

class _AddNotToDoScreenState extends State<AddNotToDoScreen>
    with TickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _goalDaysController = TextEditingController();
  TimeOfDay _reminderTime = TimeOfDay.now();
  bool _isNameEmpty = false;
  bool _isLoading = false;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    if (widget.notToDo != null) {
      _nameController.text = widget.notToDo!.name;
      _goalDaysController.text = widget.notToDo!.goalDays?.toString() ?? '';
      _reminderTime = TimeOfDay(
        hour: int.parse(widget.notToDo!.reminderTime.split(':')[0]),
        minute: int.parse(widget.notToDo!.reminderTime.split(':')[1]),
      );
    }
    _nameController.addListener(() {
      setState(() {
        _isNameEmpty = _nameController.text.isEmpty;
      });
    });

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
    _nameController.dispose();
    _goalDaysController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _saveHabit() async {
    if (_nameController.text.isEmpty) {
      setState(() => _isNameEmpty = true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final notToDo = NotToDo(
        id: widget.notToDo?.id,
        name: _nameController.text,
        goalDays:
            _goalDaysController.text.isEmpty
                ? null
                : int.parse(_goalDaysController.text),
        reminderTime:
            '${_reminderTime.hour}:${_reminderTime.minute.toString().padLeft(2, '0')}',
        currentStreak: widget.notToDo?.currentStreak ?? 0,
        lastCheckedDate: widget.notToDo?.lastCheckedDate,
        notificationId: widget.notToDo?.notificationId,
        createdAt: widget.notToDo?.createdAt ?? DateTime.now(),
      );

      final provider = Provider.of<NotToDoProvider>(context, listen: false);
      if (widget.notToDo == null) {
        await provider.addNotToDo(notToDo);
      } else {
        await provider.updateNotToDo(notToDo);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.notToDo == null
                  ? 'Habit created successfully!'
                  : 'Habit updated successfully!',
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving habit: $e'),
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
        title: Text(
          widget.notToDo == null ? 'Create New Habit' : 'Edit Habit',
          style: const TextStyle(fontWeight: FontWeight.bold),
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
          Container(
            margin: const EdgeInsets.all(8),
            child: TextButton.icon(
              onPressed: _isLoading ? null : _saveHabit,
              icon:
                  _isLoading
                      ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Theme.of(context).brightness == Brightness.dark
                                ? Colors.red[300]!
                                : Colors.red[600]!,
                          ),
                        ),
                      )
                      : const Icon(Icons.check_rounded, size: 20),
              label: Text(_isLoading ? 'Saving...' : 'Save'),
              style: TextButton.styleFrom(
                foregroundColor:
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.red[300]
                        : Colors.red[600],
                backgroundColor:
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.red[900]?.withOpacity(0.2)
                        : Colors.red[50],
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
            ),
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Habit Details Section
              _buildSectionCard(
                title: 'Habit Details',
                icon: Icons.block_rounded,
                iconColor: Colors.red,
                child: Column(
                  children: [
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Habit Name *',
                        hintText: 'e.g., Smoking, Social Media, Junk Food',
                        errorText:
                            _isNameEmpty ? 'Habit name is required' : null,
                        prefixIcon: const Icon(Icons.label_outline_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor:
                            Theme.of(context).brightness == Brightness.dark
                                ? Colors.grey[800]?.withOpacity(0.3)
                                : Colors.grey[50],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _goalDaysController,
                      decoration: InputDecoration(
                        labelText: 'Goal Days (optional)',
                        hintText: 'e.g., 30, 90, 365',
                        prefixIcon: const Icon(Icons.flag_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor:
                            Theme.of(context).brightness == Brightness.dark
                                ? Colors.grey[800]?.withOpacity(0.3)
                                : Colors.grey[50],
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Reminder Section
              _buildSectionCard(
                title: 'Daily Reminder',
                icon: Icons.notifications_active_rounded,
                iconColor: Colors.orange,
                child: _buildReminderTile(),
              ),

              const SizedBox(height: 20),

              // Motivation Section
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.black.withOpacity(0.3)
                              : Colors.black.withOpacity(0.05),
                      spreadRadius: 0,
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color:
                                  Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.green[900]?.withOpacity(0.3)
                                      : Colors.green[50],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.psychology_rounded,
                              color:
                                  Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.green[300]
                                      : Colors.green[600],
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Why Break This Habit?',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color:
                                  Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.grey[200]
                                      : Colors.grey[800],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Colors.green[900]?.withOpacity(0.1)
                                  : Colors.green[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                    ? Colors.green[700]!
                                    : Colors.green[200]!,
                          ),
                        ),
                        child: Column(
                          children: [
                            _buildMotivationItem(
                              icon: Icons.health_and_safety_rounded,
                              title: 'Better Health',
                              description:
                                  'Improve your physical and mental wellbeing',
                            ),
                            const SizedBox(height: 12),
                            _buildMotivationItem(
                              icon: Icons.savings_rounded,
                              title: 'Save Money',
                              description: 'Reduce unnecessary expenses',
                            ),
                            const SizedBox(height: 12),
                            _buildMotivationItem(
                              icon: Icons.psychology_alt_rounded,
                              title: 'Mental Clarity',
                              description: 'Gain better focus and self-control',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
    Color? iconColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:
                Theme.of(context).brightness == Brightness.dark
                    ? Colors.black.withOpacity(0.3)
                    : Colors.black.withOpacity(0.05),
            spreadRadius: 0,
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? (iconColor as MaterialColor? ?? Colors.blue)[900]
                                ?.withOpacity(0.3)
                            : (iconColor as MaterialColor? ?? Colors.blue)[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? (iconColor ?? Colors.blue)[300]
                            : (iconColor ?? Colors.blue)[600],
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? Colors.grey[200]
                            : Colors.grey[800],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildReminderTile() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final time = await showTimePicker(
            context: context,
            initialTime: _reminderTime,
          );
          if (time != null) {
            setState(() {
              _reminderTime = time;
            });
          }
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[700]!
                      : Colors.grey[300]!,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                Icons.access_time_rounded,
                color:
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[400]
                        : Colors.grey[600],
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reminder Time',
                    style: TextStyle(
                      fontSize: 14,
                      color:
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey[400]
                              : Colors.grey[600],
                    ),
                  ),
                  Text(
                    _reminderTime.format(context),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color:
                          Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey[200]
                              : Colors.grey[800],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color:
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[500]
                        : Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMotivationItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color:
              Theme.of(context).brightness == Brightness.dark
                  ? Colors.green[400]
                  : Colors.green[600],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.green[200]
                          : Colors.green[700],
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color:
                      Theme.of(context).brightness == Brightness.dark
                          ? Colors.green[300]
                          : Colors.green[600],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
