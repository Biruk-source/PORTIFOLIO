import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import 'package:animate_gradient/animate_gradient.dart';
import '../services/auth_service.dart';
import 'passenger_login_screen.dart';
import '../theme/color.dart'; // <-- IMPORTING YOUR NEW COLOR FILE

class PassengerRegisterScreen extends StatefulWidget {
  const PassengerRegisterScreen({super.key});

  @override
  State<PassengerRegisterScreen> createState() =>
      _PassengerRegisterScreenState();
}

class _PassengerRegisterScreenState extends State<PassengerRegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // --- Controllers ---
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _ecNameController = TextEditingController();
  final TextEditingController _ecPhoneController = TextEditingController();

  // --- State Variables ---
  bool _isLoading = false;
  bool _isPasswordObscured = true;
  bool _isConfirmPasswordObscured = true;
  Map<String, String>? _emergencyContact;
  final AuthService _authService = AuthService();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _ecNameController.dispose();
    _ecPhoneController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      String formattedPhone = _phoneController.text.trim();
      if (formattedPhone.startsWith('0')) {
        formattedPhone = formattedPhone.substring(1);
      }
      final String fullPhoneNumber = '+251$formattedPhone';

      final result = await _authService.registerPassenger(
        name: _nameController.text.trim(),
        phone: fullPhoneNumber,
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration successful! Please log in.'),
            backgroundColor: AppColors.accentColor, // Use your new accent color
          ),
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const PassengerLoginScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'An unknown error occurred'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _showAddEmergencyContactDialog() async {
    _ecNameController.text = _emergencyContact?['name'] ?? '';
    _ecPhoneController.text = _emergencyContact?['phone'] ?? '';

    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppColors.primaryColor.withOpacity(0.95),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Emergency Contact',
            style: TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                TextFormField(
                  controller: _ecNameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: _buildInputDecoration(
                    hintText: 'Contact Name',
                    icon: Icons.person_outline,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _ecPhoneController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.phone,
                  decoration: _buildInputDecoration(
                    hintText: 'Contact Phone',
                    icon: Icons.phone_outlined,
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.white.withOpacity(0.7)),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentColor,
                foregroundColor: Colors.black,
              ),
              child: const Text('Save Contact'),
              onPressed: () {
                setState(() {
                  final name = _ecNameController.text.trim();
                  final phone = _ecPhoneController.text.trim();
                  if (name.isNotEmpty && phone.isNotEmpty) {
                    _emergencyContact = {'name': name, 'phone': phone};
                  }
                });
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimateGradient(
        primaryColors: const [AppColors.primaryColor, AppColors.secondaryColor],
        secondaryColors: const [
          AppColors.secondaryColor,
          AppColors.primaryColor,
        ],
        duration: const Duration(seconds: 15),
        child: SafeArea(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    MediaQuery.of(context).size.height -
                    MediaQuery.of(context).padding.top,
              ),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Spacer(),
                        // --- HEADER SECTION ---
                        FadeInDown(
                          delay: const Duration(milliseconds: 200),
                          child: const Icon(
                            Icons.person_add_alt_1_rounded,
                            size: 60,
                            color: Color.fromARGB(77, 0, 235, 160),
                          ),
                        ),
                        const SizedBox(height: 24),
                        FadeInDown(
                          delay: const Duration(milliseconds: 300),
                          child: const Text(
                            'Create Account',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color.fromARGB(255, 255, 217, 0),
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        FadeInDown(
                          delay: const Duration(milliseconds: 400),
                          child: Text(
                            'Sign up to get started on your journey',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: const Color.fromARGB(
                                255,
                                255,
                                255,
                                255,
                              ).withOpacity(0.7),
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(height: 48),

                        // --- FORM FIELDS ---
                        FadeInUp(
                          delay: const Duration(milliseconds: 500),
                          child: TextFormField(
                            controller: _nameController,
                            style: const TextStyle(color: Colors.white),
                            decoration: _buildInputDecoration(
                              hintText: 'Full Name',
                              icon: Icons.person_outline,
                            ),
                            validator: (v) => (v == null || v.isEmpty)
                                ? 'Please enter your name'
                                : null,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FadeInUp(
                          delay: const Duration(milliseconds: 600),
                          child: _buildPhoneNumberField(),
                        ),
                        const SizedBox(height: 16),
                        FadeInUp(
                          delay: const Duration(milliseconds: 700),
                          child: TextFormField(
                            controller: _emailController,
                            style: const TextStyle(color: Colors.white),
                            decoration: _buildInputDecoration(
                              hintText: 'Email',
                              icon: Icons.email_outlined,
                            ),
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) => (v == null || !v.contains('@'))
                                ? 'Please enter a valid email'
                                : null,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FadeInUp(
                          delay: const Duration(milliseconds: 800),
                          child: TextFormField(
                            controller: _passwordController,
                            style: const TextStyle(color: Colors.white),
                            obscureText: _isPasswordObscured,
                            decoration: _buildInputDecoration(
                              hintText: 'Password',
                              icon: Icons.lock_outline,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _isPasswordObscured
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: Colors.white.withOpacity(0.5),
                                ),
                                onPressed: () => setState(
                                  () => _isPasswordObscured =
                                      !_isPasswordObscured,
                                ),
                              ),
                            ),
                            validator: (v) => (v == null || v.length < 8)
                                ? 'Password must be at least 8 characters'
                                : null,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FadeInUp(
                          delay: const Duration(milliseconds: 900),
                          child: TextFormField(
                            controller: _confirmPasswordController,
                            style: const TextStyle(color: Colors.white),
                            obscureText: _isConfirmPasswordObscured,
                            decoration: _buildInputDecoration(
                              hintText: 'Confirm Password',
                              icon: Icons.lock_person_outlined,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _isConfirmPasswordObscured
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: Colors.white.withOpacity(0.5),
                                ),
                                onPressed: () => setState(
                                  () => _isConfirmPasswordObscured =
                                      !_isConfirmPasswordObscured,
                                ),
                              ),
                            ),
                            validator: (v) => (v != _passwordController.text)
                                ? 'Passwords do not match'
                                : null,
                          ),
                        ),
                        const SizedBox(height: 24),

                        FadeInUp(
                          delay: const Duration(milliseconds: 1000),
                          child: _buildEmergencyContactSection(),
                        ),
                        const SizedBox(height: 24),

                        // --- REGISTER BUTTON ---
                        FadeInUp(
                          delay: const Duration(milliseconds: 1100),
                          child: _isLoading
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.accentColor,
                                  ),
                                )
                              : ElevatedButton(
                                  onPressed: _register,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color.fromARGB(255, 34, 253, 5),
                                    foregroundColor: const Color.fromARGB(
                                      255,
                                      4,
                                      66,
                                      192,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 8,
                                    shadowColor: const Color.fromARGB(
                                      255,
                                      143,
                                      171,
                                      0,
                                    ).withOpacity(0.4),
                                  ),
                                  child: const Text(
                                    'CREATE ACCOUNT',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                        ),
                        const Spacer(),
                        FadeInUp(
                          delay: const Duration(milliseconds: 1200),
                          child: _buildLoginLink(),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
      prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.7)),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white.withOpacity(0.1),
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accentColor, width: 2),
      ),
    );
  }

  TextFormField _buildPhoneNumberField() {
    return TextFormField(
      controller: _phoneController,
      style: const TextStyle(color: Colors.white),
      keyboardType: TextInputType.phone,
      decoration: InputDecoration(
        hintText: '912 345 678',
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
        prefixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 12.0),
              child: Icon(
                Icons.phone_outlined,
                color: Colors.white.withOpacity(0.7),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '+251',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
            ),
          ],
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.1),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accentColor, width: 2),
        ),
      ),
      validator: (v) => (v == null || !RegExp(r'^(0?9)\d{8}$').hasMatch(v))
          ? 'Enter a valid 9-digit number'
          : null,
    );
  }

  Widget _buildEmergencyContactSection() {
    if (_emergencyContact != null) {
      return Card(
        color: Colors.white.withOpacity(0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.white.withOpacity(0.2)),
        ),
        child: ListTile(
          leading: const Icon(
            Icons.contact_emergency_rounded,
            color: AppColors.accentColor,
          ),
          title: Text(
            _emergencyContact!['name']!,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            _emergencyContact!['phone']!,
            style: TextStyle(color: Colors.white.withOpacity(0.7)),
          ),
          trailing: IconButton(
            icon: Icon(
              Icons.edit_rounded,
              color: Colors.white.withOpacity(0.7),
            ),
            onPressed: () => _showAddEmergencyContactDialog(),
          ),
        ),
      );
    } else {
      return OutlinedButton.icon(
        onPressed: () => _showAddEmergencyContactDialog(),
        icon: const Icon(Icons.add, size: 20),
        label: const Text('Add Emergency Contact (Optional)'),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white.withOpacity(0.8),
          padding: const EdgeInsets.symmetric(vertical: 12),
          side: BorderSide(color: Colors.white.withOpacity(0.2)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Already have an account? ",
          style: TextStyle(color: Colors.white.withOpacity(0.7)),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const PassengerLoginScreen(),
            ),
          ),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
          ),
          child: const Text(
            'Sign In',
            style: TextStyle(
              color: Color.fromARGB(255, 184, 249, 4),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
