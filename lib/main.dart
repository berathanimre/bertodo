import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:bertodo/providers/task_provider.dart';
import 'package:bertodo/providers/not_to_do_provider.dart';
import 'package:bertodo/providers/settings_provider.dart';
import 'package:bertodo/screens/main_screen.dart';
import 'package:bertodo/services/notification_service.dart';
import 'package:bertodo/services/settings_service.dart';
import 'package:bertodo/services/bootstrap_service.dart';
import 'package:bertodo/services/settings_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  await BootstrapService.rescheduleNotifications();

  final SettingsService settingsService = SettingsService();
  final String initialThemeMode = await settingsService.getThemeMode();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        ChangeNotifierProvider(create: (_) => NotToDoProvider()),
        ChangeNotifierProvider(
          create:
              (_) =>
                  SettingsProvider(initialThemeMode: initialThemeMode)
                    ..loadSettings(),
        ),
      ],
      child: const TodoApp(),
    ),
  );
}

class TodoApp extends StatelessWidget {
  const TodoApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final themeMode = Provider.of<SettingsProvider>(context).themeMode;
    return MaterialApp(
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: themeMode == 'light' ? ThemeMode.light : ThemeMode.dark,
      home: MainScreen(),
    );
  }
}
