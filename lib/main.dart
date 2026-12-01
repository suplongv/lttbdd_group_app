import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/reminder_provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'services/telemetry_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Bật giám sát lỗi & phân tích người dùng ẩn danh
  await TelemetryService().initializeGlobalErrorHandling();

  // Bật Offline Persistence cho Cloud Firestore (hỗ trợ mượt khi mất mạng)
  try {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (_) {}

  runApp(const ExpensePlannerApp());
}

class ExpensePlannerApp extends StatelessWidget {
  const ExpensePlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final analyticsObserver = TelemetryService().buildNavigatorObserver();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ReminderProvider()..loadSettings()),
        ChangeNotifierProxyProvider<AuthProvider, ExpenseProvider>(
          create: (_) => ExpenseProvider(),
          update: (_, auth, expenseProvider) {
            final provider = expenseProvider ?? ExpenseProvider();
            provider.setCurrentAppUser(auth.user);
            return provider;
          },
        ),
      ],
      child: MaterialApp(
        title: 'Sổ Chi Tiêu & Quỹ Tiết Kiệm Thông Minh',
        debugShowCheckedModeBanner: false,
        navigatorObservers: [
          if (analyticsObserver != null) analyticsObserver,
        ],
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF223B20),
            primary: const Color(0xFF223B20),
            secondary: const Color(0xFFD6E6B8),
            surface: Colors.white,
          ),
          scaffoldBackgroundColor: const Color(0xFFF8FAF7),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF223B20),
            elevation: 0,
            centerTitle: false,
          ),
        ),
        home: Consumer<AuthProvider>(
          builder: (context, auth, _) {
            if (auth.isAuthenticated) {
              return const MainNavigationScreen();
            }
            return const LoginScreen();
          },
        ),
      ),
    );
  }
}
