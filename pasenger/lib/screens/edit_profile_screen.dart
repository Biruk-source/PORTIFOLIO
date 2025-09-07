// lib/screens/edit_profile_screen.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> initialProfileData;

  const EditProfileScreen({super.key, required this.initialProfileData});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmNewPasswordController =
      TextEditingController();

  List<Map<String, String>> _emergencyContacts = [];
  final List<TextEditingController> _ecNameControllers = [];
  final List<TextEditingController> _ecPhoneControllers = [];

  // State for password visibility
  bool _isNewPasswordObscured = true;
  bool _isConfirmPasswordObscured = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialProfileData['name'],
    );
    _emailController = TextEditingController(
      text: widget.initialProfileData['email'],
    );

    // Handle phone number formatting
    String initialPhone = widget.initialProfileData['phone'] ?? '';
    if (initialPhone.startsWith('+251')) {
      initialPhone = initialPhone.substring(4); // Remove '+251'
    }
    _phoneController = TextEditingController(text: initialPhone);

    // Parse emergency contacts
    if (widget.initialProfileData['emergencyContacts'] != null &&
        widget.initialProfileData['emergencyContacts'].isNotEmpty) {
      try {
        final List<dynamic> parsedContacts = jsonDecode(
          widget.initialProfileData['emergencyContacts'],
        );
        _emergencyContacts = parsedContacts
            .map((c) => Map<String, String>.from(c))
            .toList();
      } catch (e) {
        debugPrint('Error parsing initial emergency contacts: $e');
      }
    }
    _initializeEmergencyContactControllers();
  }

  void _initializeEmergencyContactControllers() {
    _ecNameControllers.clear();
    _ecPhoneControllers.clear();
    for (var contact in _emergencyContacts) {
      _ecNameControllers.add(TextEditingController(text: contact['name']));
      _ecPhoneControllers.add(TextEditingController(text: contact['phone']));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _newPasswordController.dispose();
    _confirmNewPasswordController.dispose();
    for (var controller in _ecNameControllers) {
      controller.dispose();
    }
    for (var controller in _ecPhoneControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addEmergencyContactField() {
    setState(() {
      _emergencyContacts.add({'name': '', 'phone': ''});
      _ecNameControllers.add(TextEditingController());
      _ecPhoneControllers.add(TextEditingController());
    });
  }

  void _removeEmergencyContactField(int index) {
    setState(() {
      _ecNameControllers[index].dispose();
      _ecPhoneControllers[index].dispose();
      _ecNameControllers.removeAt(index);
      _ecPhoneControllers.removeAt(index);
      _emergencyContacts.removeAt(index);
    });
  }

  Future<void> _updateProfile() async {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      // Prepare emergency contacts
      List<Map<String, String>> updatedEmergencyContacts = [];
      for (int i = 0; i < _emergencyContacts.length; i++) {
        final name = _ecNameControllers[i].text.trim();
        final phone = _ecPhoneControllers[i].text.trim();
        if (name.isNotEmpty || phone.isNotEmpty) {
          updatedEmergencyContacts.add({'name': name, 'phone': phone});
        }
      }

      String? newPassword = _newPasswordController.text.isNotEmpty
          ? _newPasswordController.text
          : null;

      // Re-add prefix for backend
      final String fullPhoneNumber = '+251${_phoneController.text.trim()}';

      final result = await _authService.updatePassengerProfile(
        name: _nameController.text.trim(),
        phone: fullPhoneNumber,
        email: _emailController.text.trim(),
        password: newPassword,
        emergencyContacts: updatedEmergencyContacts,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Profile updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop(true); // Pop and signal success
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to update profile.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color backgroundColor = Color(0xFF1A1A1A);
    const Color primaryColor = Color(0xFF2C2C2C);
    const Color accentColor = Color(0xFFFFC107);

    return Scaffold(
      backgroundColor: const Color(0xFF0047AB),
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: const Color(0xFF0047AB),
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          children: [
            // --- PERSONAL INFO SECTION ---
            _buildSectionHeader('Personal Information'),
            _buildTextFormField(
              controller: _nameController,
              hintText: 'Full Name',
              icon: Icons.person_outline,
              validator: (v) =>
                  v == null || v.isEmpty ? 'Please enter your name' : null,
            ),
            const SizedBox(height: 16),
            _buildPhoneNumberField(),
            const SizedBox(height: 16),
            _buildTextFormField(
              controller: _emailController,
              hintText: 'Email',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (v) => (v == null || !v.contains('@'))
                  ? 'Enter a valid email'
                  : null,
            ),

            // --- PASSWORD SECTION ---
            const SizedBox(height: 32),
            _buildSectionHeader('Change Password (Optional)'),
            _buildTextFormField(
              controller: _newPasswordController,
              hintText: 'New Password',
              icon: Icons.lock_outline,
              obscureText: _isNewPasswordObscured,
              suffixIcon: IconButton(
                icon: Icon(
                  _isNewPasswordObscured
                      ? Icons.visibility_off
                      : Icons.visibility,
                  color: Colors.white54,
                ),
                onPressed: () => setState(
                  () => _isNewPasswordObscured = !_isNewPasswordObscured,
                ),
              ),
              validator: (v) {
                if (v != null && v.isNotEmpty && v.length < 8) {
                  return 'Password must be at least 8 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildTextFormField(
              controller: _confirmNewPasswordController,
              hintText: 'Confirm New Password',
              icon: Icons.lock_outline,
              obscureText: _isConfirmPasswordObscured,
              suffixIcon: IconButton(
                icon: Icon(
                  _isConfirmPasswordObscured
                      ? Icons.visibility_off
                      : Icons.visibility,
                  color: Colors.white54,
                ),
                onPressed: () => setState(
                  () =>
                      _isConfirmPasswordObscured = !_isConfirmPasswordObscured,
                ),
              ),
              validator: (v) {
                if (_newPasswordController.text.isNotEmpty &&
                    v != _newPasswordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),

            // --- EMERGENCY CONTACTS SECTION ---
            const SizedBox(height: 32),
            _buildSectionHeader('Emergency Contacts'),
            ..._emergencyContacts.asMap().entries.map((entry) {
              int index = entry.key;
              return _buildEmergencyContactCard(index);
            }),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _addEmergencyContactField,
              icon: const Icon(Icons.add, size: 20),
              label: const Text('Add Contact'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: BorderSide(color: Colors.white.withOpacity(0.2)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                backgroundColor: primaryColor.withOpacity(0.5),
              ),
            ),

            // --- SAVE BUTTON ---
            const SizedBox(height: 40),
            _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: accentColor),
                  )
                : ElevatedButton(
                    onPressed: _updateProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 8,
                      shadowColor: accentColor.withOpacity(0.4),
                    ),
                    child: const Text(
                      'SAVE CHANGES',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // --- WIDGET BUILDERS ---

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.white.withOpacity(0.8),
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      keyboardType: keyboardType,
      obscureText: obscureText,
      
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
        prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.7)),
        suffixIcon: Icon(Icons.edit_rounded, color: Colors.white.withOpacity(0.7)),
        filled: true,
        fillColor: const Color(0xFF2C2C2C),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      validator: validator,
    );
  }

  Widget _buildPhoneNumberField() {
    return TextFormField(
      controller: _phoneController,
      style: const TextStyle(color: Colors.white),
      keyboardType: TextInputType.phone,
      decoration: InputDecoration(
        hintText: '928211778',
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
              margin: const EdgeInsets.only(left: 8, right: 8),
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
        fillColor: const Color(0xFF2C2C2C),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      validator: (v) {
        if (v == null || v.isEmpty) return 'Please enter your phone number';
        if (!RegExp(r'^(0?9)\d{8}$').hasMatch(v))
          return 'Enter a valid 9 or 10-digit number';
        return null;
      },
    );
  }

  Widget _buildEmergencyContactCard(int index) {
    return Card(
      color: const Color(0xFF2C2C2C),
      margin: const EdgeInsets.only(bottom: 16.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Contact ${index + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.remove_circle,
                    color: Colors.redAccent,
                  ),
                  onPressed: () => _removeEmergencyContactField(index),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildTextFormField(
              controller: _ecNameControllers[index],
              hintText: 'Contact Name',
              icon: Icons.person_outline,
              validator: (v) {
                if (_ecPhoneControllers[index].text.isNotEmpty &&
                    (v == null || v.isEmpty)) {
                  return 'Enter name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _buildTextFormField(
              controller: _ecPhoneControllers[index],
              hintText: 'Contact Phone',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (v) {
                if (_ecNameControllers[index].text.isNotEmpty &&
                    (v == null || v.isEmpty)) {
                  return 'Enter phone';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }
}
