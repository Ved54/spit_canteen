import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'screens/login_screen.dart';
import 'providers/app_provider.dart';
import 'utils/app_theme.dart';
import 'services/api_service.dart';
import 'screens/student/student_home_screen.dart';
import 'screens/vendor/vendor_home_screen.dart';
import 'screens/admin/admin_home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Widget _home = const LoginScreen();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final isLoggedIn = await ApiService.isLoggedIn();
    if (isLoggedIn) {
      final role = await ApiService.getUserRole();
      final userData = await ApiService.getUserData();
      final token = await ApiService.getToken();

      Widget homeScreen;
      switch (role?.toLowerCase()) {
        case 'student':
          homeScreen = const StudentHomeScreen();
          break;
        case 'vendor':
          homeScreen = const VendorHomeScreen();
          break;
        case 'admin':
          homeScreen = const AdminHomeScreen();
          break;
        default:
          homeScreen = const LoginScreen();
      }

      if (mounted) {
        setState(() {
          _home = homeScreen;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: MaterialApp(
        title: 'College Canteen',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppTheme.primaryColor,
            brightness: Brightness.light,
          ),
          textTheme: GoogleFonts.poppinsTextTheme(),
          scaffoldBackgroundColor: AppTheme.backgroundColor,
          appBarTheme: AppBarTheme(
            elevation: 0,
            centerTitle: true,
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            titleTextStyle: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
        home: _isLoading
            ? const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              )
            : _home,
      ),
    );
  }
}