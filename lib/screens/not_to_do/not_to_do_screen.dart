import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:confetti/confetti.dart';
import '../../providers/not_to_do_provider.dart';
import 'add_not_to_do_screen.dart';
import '../../services/database_service.dart';
import 'package:bertodo/models/milestone.dart';

class NotToDoScreen extends StatefulWidget {
  @override
  _NotToDoScreenState createState() => _NotToDoScreenState();
}

class _NotToDoScreenState extends State<NotToDoScreen>
    with TickerProviderStateMixin {
  late ConfettiController _confettiController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    Provider.of<NotToDoProvider>(context, listen: false).loadNotToDoItems();

    _confettiController = ConfettiController(
      duration: const Duration(seconds: 2),
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  bool _isCheckedToday(DateTime? lastCheckedDate) {
    if (lastCheckedDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final checkedDay = DateTime(
      lastCheckedDate.year,
      lastCheckedDate.month,
      lastCheckedDate.day,
    );
    return checkedDay.isAtSameMomentAs(today);
  }

  void _celebrateSuccess() {
    _confettiController.play();
    _pulseController.forward().then((_) {
      _pulseController.reverse();
    });
  }

  Color _getStreakColor(int streak, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (streak >= 100) return isDark ? Colors.purple[300]! : Colors.purple;
    if (streak >= 60) return isDark ? Colors.indigo[300]! : Colors.indigo;
    if (streak >= 30) return isDark ? Colors.blue[300]! : Colors.blue;
    if (streak >= 14) return isDark ? Colors.green[300]! : Colors.green;
    if (streak >= 7) return isDark ? Colors.orange[300]! : Colors.orange;
    return isDark ? Colors.grey[400]! : Colors.grey[600]!;
  }

  IconData _getStreakIcon(int streak) {
    if (streak >= 100) return Icons.emoji_events;
    if (streak >= 60) return Icons.star;
    if (streak >= 30) return Icons.local_fire_department;
    if (streak >= 14) return Icons.trending_up;
    if (streak >= 7) return Icons.favorite;
    return Icons.radio_button_unchecked;
  }

  @override
  Widget build(BuildContext context) {
    final notToDoProvider = Provider.of<NotToDoProvider>(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Break Bad Habits',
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
      ),
      body: Stack(
        children: [
          notToDoProvider.notToDoItems.isEmpty
              ? _buildEmptyState()
              : _buildHabitsList(notToDoProvider),

          // Confetti overlay
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.pink,
                Colors.orange,
                Colors.purple,
                Colors.red,
                Colors.yellow,
              ],
              maxBlastForce: 20,
              minBlastForce: 5,
            ),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [Colors.blue[400]!, Colors.blue[600]!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.3),
              spreadRadius: 2,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: FloatingActionButton(
          onPressed: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AddNotToDoScreen()),
            );
            if (result != null) {
              notToDoProvider.loadNotToDoItems();
            }
          },
          child: Icon(Icons.add, size: 28),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.self_improvement,
            size: 80,
            color:
                Theme.of(context).brightness == Brightness.dark
                    ? Colors.grey[600]
                    : Colors.grey[400],
          ),
          SizedBox(height: 24),
          Text(
            'No bad habits to track',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[300]
                      : Colors.grey[600],
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Add a habit you want to quit\nand start your journey!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? Colors.grey[400]
                      : Colors.grey[500],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitsList(NotToDoProvider notToDoProvider) {
    return ListView.builder(
      padding: EdgeInsets.all(16),
      physics: AlwaysScrollableScrollPhysics(),
      itemCount: notToDoProvider.notToDoItems.length,
      itemBuilder: (context, index) {
        final item = notToDoProvider.notToDoItems[index];
        final isCheckedToday = _isCheckedToday(item.lastCheckedDate);

        return FutureBuilder<List<Milestone>>(
          future: DatabaseService().getMilestonesByNotToDoId(item.id!),
          builder: (context, snapshot) {
            final milestones = snapshot.data ?? [];
            final achievedMilestones =
                milestones.where((m) => m.achievedAt != null).toList();
            final progress =
                item.goalDays != null
                    ? (item.currentStreak / item.goalDays!).clamp(0.0, 1.0)
                    : 0.0;

            return Container(
              margin: EdgeInsets.only(bottom: 16),
              child: ScaleTransition(
                scale: _pulseAnimation,
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color:
                            Theme.of(context).brightness == Brightness.dark
                                ? Colors.black.withOpacity(0.3)
                                : Colors.black.withOpacity(0.05),
                        spreadRadius: 0,
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddNotToDoScreen(notToDo: item),
                          ),
                        );
                        if (result != null) {
                          notToDoProvider.loadNotToDoItems();
                        }
                      },
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header row
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: _getStreakColor(
                                      item.currentStreak,
                                      context,
                                    ).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    _getStreakIcon(item.currentStreak),
                                    color: _getStreakColor(
                                      item.currentStreak,
                                      context,
                                    ),
                                    size: 24,
                                  ),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              Theme.of(context).brightness ==
                                                      Brightness.dark
                                                  ? Colors.grey[200]
                                                  : Colors.grey[800],
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.local_fire_department,
                                            size: 16,
                                            color: _getStreakColor(
                                              item.currentStreak,
                                              context,
                                            ),
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            '${item.currentStreak} day streak',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: _getStreakColor(
                                                item.currentStreak,
                                                context,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                // Check button
                                GestureDetector(
                                  onTap:
                                      isCheckedToday
                                          ? null
                                          : () async {
                                            await notToDoProvider.checkNotToDo(
                                              item.id!,
                                            );
                                            _celebrateSuccess();
                                          },
                                  child: AnimatedContainer(
                                    duration: Duration(milliseconds: 200),
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color:
                                          isCheckedToday
                                              ? Colors.green[400]
                                              : (Theme.of(context).brightness ==
                                                      Brightness.dark
                                                  ? Colors.grey[800]
                                                  : Colors.grey[100]),
                                      borderRadius: BorderRadius.circular(25),
                                      border: Border.all(
                                        color:
                                            isCheckedToday
                                                ? Colors.green[400]!
                                                : (Theme.of(
                                                          context,
                                                        ).brightness ==
                                                        Brightness.dark
                                                    ? Colors.grey[600]!
                                                    : Colors.grey[300]!),
                                        width: 2,
                                      ),
                                      boxShadow:
                                          isCheckedToday
                                              ? [
                                                BoxShadow(
                                                  color: Colors.green
                                                      .withOpacity(0.3),
                                                  spreadRadius: 2,
                                                  blurRadius: 8,
                                                ),
                                              ]
                                              : null,
                                    ),
                                    child: Icon(
                                      isCheckedToday ? Icons.check : Icons.add,
                                      color:
                                          isCheckedToday
                                              ? Colors.white
                                              : (Theme.of(context).brightness ==
                                                      Brightness.dark
                                                  ? Colors.grey[300]
                                                  : Colors.grey[600]),
                                      size: 24,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8),
                                // Delete button
                                IconButton(
                                  onPressed: () async {
                                    final shouldDelete = await showDialog<bool>(
                                      context: context,
                                      builder:
                                          (context) => AlertDialog(
                                            title: Text('Delete Habit'),
                                            content: Text(
                                              'Are you sure you want to delete this habit? This action cannot be undone.',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed:
                                                    () => Navigator.pop(
                                                      context,
                                                      false,
                                                    ),
                                                child: Text('Cancel'),
                                              ),
                                              TextButton(
                                                onPressed:
                                                    () => Navigator.pop(
                                                      context,
                                                      true,
                                                    ),
                                                child: Text(
                                                  'Delete',
                                                  style: TextStyle(
                                                    color: Colors.red,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                    );
                                    if (shouldDelete == true) {
                                      await notToDoProvider.deleteNotToDo(
                                        item.id!,
                                      );
                                    }
                                  },
                                  icon: Icon(Icons.delete_outline),
                                  color: Colors.red[400],
                                ),
                              ],
                            ),

                            SizedBox(height: 16),

                            // Progress bar
                            if (item.goalDays != null) ...[
                              Row(
                                children: [
                                  Text(
                                    'Goal Progress',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? Colors.grey[400]
                                              : Colors.grey[600],
                                    ),
                                  ),
                                  Spacer(),
                                  Text(
                                    '${item.currentStreak}/${item.goalDays} days',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? Colors.grey[400]
                                              : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  backgroundColor:
                                      Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.grey[700]
                                          : Colors.grey[200],
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _getStreakColor(
                                      item.currentStreak,
                                      context,
                                    ),
                                  ),
                                  minHeight: 8,
                                ),
                              ),
                              SizedBox(height: 12),
                            ],

                            // Info row
                            Row(
                              children: [
                                Icon(
                                  Icons.notifications_outlined,
                                  size: 16,
                                  color:
                                      Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.grey[400]
                                          : Colors.grey[500],
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Reminder: ${item.reminderTime}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color:
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.grey[300]
                                            : Colors.grey[600],
                                  ),
                                ),
                                if (achievedMilestones.isNotEmpty) ...[
                                  SizedBox(width: 20),
                                  Icon(
                                    Icons.emoji_events,
                                    size: 16,
                                    color: Colors.amber[600],
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    '${achievedMilestones.length} milestone${achievedMilestones.length > 1 ? 's' : ''}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color:
                                          Theme.of(context).brightness ==
                                                  Brightness.dark
                                              ? Colors.grey[300]
                                              : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ],
                            ),

                            // Status message
                            if (isCheckedToday) ...[
                              SizedBox(height: 12),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? Colors.green[900]?.withOpacity(0.3)
                                          : Colors.green[50],
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color:
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.green[400]!
                                            : Colors.green[200]!,
                                  ),
                                ),
                                child: Text(
                                  '✅ Great job! You avoided this habit today',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Colors.green[300]
                                            : Colors.green[700],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
