import 'package:flutter/material.dart';
import '/screens/home_screen.dart';
import '/screens/passenger_login_screen.dart';
import '/services/auth_service.dart'; // Import your AuthService

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Use the AuthService for token retrieval
  final AuthService _authService = AuthService(); // Instantiate AuthService
  Widget _initialScreen =
      const CircularProgressIndicator(); // Default loading state

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    // Now gets the token via AuthService, which uses secure storage
    final String? authToken = await _authService.getAuthToken();

    setState(() {
      if (authToken != null && authToken.isNotEmpty) {
        _initialScreen = const HomeScreen();
      } else {
        _initialScreen = const PassengerLoginScreen();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rideshare Passenger App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: Scaffold(body: Center(child: _initialScreen)),
    );
  }
}
