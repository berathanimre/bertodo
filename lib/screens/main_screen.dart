import 'package:flutter/material.dart';
import 'todo/home_screen.dart';
import 'not_to_do/not_to_do_screen.dart';
import 'package:bertodo/screens/settings/settings_screen.dart';
import 'package:bertodo/screens/mood_tracking/mood_tracking_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    HomeScreen(),
    NotToDoScreen(),
    MoodTrackingScreen(),
    SettingsScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.black.withOpacity(0.3)
                  : Colors.black.withOpacity(0.1),
              spreadRadius: 0,
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          child: BottomNavigationBar(
            items: [
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    _selectedIndex == 0 ? Icons.checklist_rounded : Icons.checklist_outlined,
                    size: 26,
                  ),
                ),
                label: 'Tasks',
              ),
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    _selectedIndex == 1 ? Icons.block_rounded : Icons.block_outlined,
                    size: 26,
                  ),
                ),
                label: 'Habits',
              ),
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    _selectedIndex == 2 ? Icons.mood_rounded : Icons.mood_outlined,
                    size: 26,
                  ),
                ),
                label: 'Mood',
              ),
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    _selectedIndex == 3 ? Icons.settings_rounded : Icons.settings_outlined,
                    size: 26,
                  ),
                ),
                label: 'Settings',
              ),
            ],
            currentIndex: _selectedIndex,
            onTap: _onItemTapped,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Theme.of(context).brightness == Brightness.dark
                ? Colors.grey[900]
                : Colors.white,
            selectedItemColor: Theme.of(context).brightness == Brightness.dark
                ? Colors.blue[300]
                : Colors.blue[600],
            unselectedItemColor: Theme.of(context).brightness == Brightness.dark
                ? Colors.grey[500]
                : Colors.grey[600],
            selectedFontSize: 12,
            unselectedFontSize: 12,
            elevation: 0,
          ),
        ),
      ),
    );
  }
}