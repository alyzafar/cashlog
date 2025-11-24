import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart'; // Add this import
import 'screens/note_details_screen.dart'; // Add this import
import 'services/notification_service.dart';
import 'models/finance_note.dart';

// Global key for navigation
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();
  Hive.registerAdapter(FinanceNoteAdapter());

  // Open Hive box for storing notes
  await Hive.openBox<FinanceNote>('finance_notes');

  runApp(const CashLogApp());
}

class CashLogApp extends StatefulWidget {
  const CashLogApp({super.key});

  @override
  State<CashLogApp> createState() => _CashLogAppState();
}

class _CashLogAppState extends State<CashLogApp> {
  @override
  void initState() {
    super.initState();
    // Delay notification initialization to prevent blocking UI
    Future.delayed(const Duration(seconds: 1), () {
      _initializeNotifications();
    });
  }

  void _initializeNotifications() async {
    try {
      await NotificationService().initialize(onTap: _handleNotificationTap);
    } catch (e) {
      print('Notification initialization failed: $e');
      // Continue without notifications
    }
  }

  void _handleNotificationTap(String title, String body, double? amount) {
    // Remove the CashLog Reminder prefix if present
    final cleanTitle = title.replaceAll('💰 CashLog Reminder', '').trim();
    
    // Create a temporary note from the notification data
    final tempNote = FinanceNote(
      title: cleanTitle.isNotEmpty ? cleanTitle : 'Reminder',
      tag: 'Reminder',
      createdAt: DateTime.now(),
      amount: amount,
      reminderDate: DateTime.now(),
    );

    // Navigate to note details screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (context) => NoteDetailsScreen(
            note: tempNote,
            onNoteUpdated: () {
              // Handle update if needed
            },
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CashLog',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData( // Changed from CardTheme to CardThemeData
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}