import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../utils/app_theme.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_textfield.dart';
import '../services/api_constants.dart';
import '../services/api_service.dart';
import 'student/student_home_screen.dart';
import 'vendor/vendor_home_screen.dart';
import 'admin/admin_home_screen.dart';
import 'student/student_register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedRole = 'Student';
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Email validation based on role
  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your email';
    }

    // For students, enforce @spit.ac.in domain
    if (_selectedRole == 'Student') {
      if (!value.endsWith('@spit.ac.in')) {
        return 'Please use your college email (@spit.ac.in)';
      }
      final emailRegex = RegExp(r'^[\w-\.]+@spit\.ac\.in$');
      if (!emailRegex.hasMatch(value)) {
        return 'Please enter a valid email address';
      }
    } else {
      // For vendor and admin, basic email validation
      final emailRegex = RegExp(r'^[\w-\.]+@[\w-]+\.[a-z]{2,}$', caseSensitive: false);
      if (!emailRegex.hasMatch(value)) {
        return 'Please enter a valid email address';
      }
    }
    return null;
  }

  // Password validation
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    return null;
  }

  // API Integration - Login using Service
  Future<void> _handleLogin() async {
    // Validate form first
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Determine the API endpoint based on role
      String endpoint;
      switch (_selectedRole) {
        case 'Student':
          endpoint = ApiConstants.studentLogin;
          break;
        case 'Vendor':
          endpoint = ApiConstants.vendorLogin;
          break;
        case 'Admin':
          endpoint = ApiConstants.adminLogin;
          break;
        default:
          endpoint = ApiConstants.studentLogin;
      }

      // Make API call using ApiService
      final response = await ApiService.post(
        endpoint,
        {
          'email': _emailController.text.trim(),
          'password': _passwordController.text,
        },
        requiresAuth: false,
      );

      setState(() {
        _isLoading = false;
      });

      if (response['success'] == true) {
        // Extract data from response
        final data = response['data'];
        final token = data['token'];
        final user = data['user'];
        final role = data['role'] ?? _selectedRole.toLowerCase();

        // Save auth data using ApiService
        await ApiService.saveAuthData(
          token: token,
          role: role,
          userId: user['id'],
          userName: user['name'] ?? user['business_name'] ?? 'User',
          userData: user, // Save full user data
        );

        // Update provider
        if (mounted) {
          final provider = Provider.of<AppProvider>(context, listen: false);
          provider.setUserRole(_selectedRole);
          provider.setAuthToken(token);
          provider.setUserData(user);

          // Navigate to appropriate home screen
          Widget homeScreen;
          switch (_selectedRole) {
            case 'Student':
              homeScreen = const StudentHomeScreen();
              break;
            case 'Vendor':
              homeScreen = const VendorHomeScreen();
              break;
            case 'Admin':
              homeScreen = const AdminHomeScreen();
              break;
            default:
              homeScreen = const StudentHomeScreen();
          }

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => homeScreen),
          );

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message'] ?? 'Login successful!'),
              backgroundColor: AppTheme.successColor,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        // Login failed
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                response['error']?['message'] ??
                    response['message'] ??
                    'Login failed. Please check your credentials.',
              ),
              backgroundColor: AppTheme.errorColor,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('An error occurred: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _navigateToRegister() {
    // Only students can register
    if (_selectedRole == 'Student') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const StudentRegisterScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.paddingLarge),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 40),

                // Logo/Icon
                Container(
                  height: 100,
                  width: 100,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.restaurant_menu,
                    size: 50,
                    color: AppTheme.primaryColor,
                  ),
                ),

                const SizedBox(height: 24),

                // Title
                const Text(
                  'College Canteen',
                  style: AppTheme.heading1,
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 8),

                Text(
                  'Pre-order your meals',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 40),

                // Role Selection
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.paddingMedium,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                    border: Border.all(color: AppTheme.dividerColor),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedRole,
                      isExpanded: true,
                      icon: const Icon(Icons.arrow_drop_down),
                      items: ['Student', 'Vendor', 'Admin']
                          .map((role) => DropdownMenuItem(
                        value: role,
                        child: Text(
                          role,
                          style: AppTheme.bodyLarge,
                        ),
                      ))
                          .toList(),
                      onChanged: _isLoading ? null : (value) {
                        setState(() {
                          _selectedRole = value!;
                          // Clear email field when role changes
                          _emailController.clear();
                        });
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Email hint for students
                if (_selectedRole == 'Student')
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 16,
                          color: AppTheme.primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Use your college email (@spit.ac.in)',
                            style: AppTheme.bodySmall.copyWith(
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Email Field
                CustomTextField(
                  controller: _emailController,
                  label: 'Email',
                  hint: _selectedRole == 'Student'
                      ? 'yourname@spit.ac.in'
                      : 'Enter your email',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  enabled: !_isLoading,
                  validator: _validateEmail,
                ),

                const SizedBox(height: 16),

                // Password Field
                CustomTextField(
                  controller: _passwordController,
                  label: 'Password',
                  hint: 'Enter your password',
                  prefixIcon: Icons.lock_outline,
                  obscureText: _obscurePassword,
                  enabled: !_isLoading,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  validator: _validatePassword,
                ),

                const SizedBox(height: 24),

                // Login Button
                CustomButton(
                  text: _isLoading ? 'Logging in...' : 'Login',
                  onPressed: _isLoading ? () {} : _handleLogin,
                  isLoading: _isLoading,
                ),

                const SizedBox(height: 16),

                // Register Link - Only for Students
                if (_selectedRole == 'Student')
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Don't have an account? ",
                        style: AppTheme.bodyMedium.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      TextButton(
                        onPressed: _isLoading ? null : _navigateToRegister,
                        child: const Text(
                          'Register',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}