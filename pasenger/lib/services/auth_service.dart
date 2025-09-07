// lib/services/auth_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';
import 'auth_storage_service.dart';

class AuthService {
  final AuthStorageService _storageService = AuthStorageService();

  Future<String?> getAuthToken() => _storageService.getAuthToken();
  Future<String?> getPassengerId() => _storageService.getPassengerId();
  Future<void> clearAuthToken() => _storageService.clearAllAuthData();
  Future<Map<String, dynamic>?> getCachedPassengerProfile() =>
      _storageService.getCachedProfile();

  Future<Map<String, dynamic>> registerPassenger({
    required String name,
    required String phone,
    required String email,
    required String password,
    List<Map<String, String>>? emergencyContacts,
  }) async {
    // Corrected Path for Registration
    final url = Uri.parse('${ApiConstants.authBaseUrl}/passenger/register');
    try {
      final Map<String, dynamic> body = {
        'name': name,
        'phone': phone,
        'email': email,
        'password': password,
      };
      if (emergencyContacts != null && emergencyContacts.isNotEmpty) {
        body['emergencyContacts'] = jsonEncode(emergencyContacts);
      }
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      final responseBody = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'data': responseBody};
      } else {
        return {
          'success': false,
          'message': responseBody['message'] ?? 'Registration failed',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> loginPassenger({
    required String email,
    required String password,
  }) async {
    // *** THIS IS THE FIX ***
    // The path should not contain '/auth'. The base URL already has '/api'.
    final loginUrl = Uri.parse('${ApiConstants.authBaseUrl}/passenger/login');
    try {
      final response = await http.post(
        loginUrl,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      // Check if the response is HTML before trying to decode JSON
      if (response.headers['content-type']?.contains('text/html') ?? false) {
        print(
          '🚨 ERROR: Server returned an HTML page, not JSON. Check the URL path.',
        );
        return {
          'success': false,
          'message': 'Invalid API endpoint. Please contact support.',
        };
      }

      final responseBody = jsonDecode(response.body);

      if (response.statusCode != 200) {
        return {
          'success': false,
          'message': responseBody['message'] ?? 'Login failed',
        };
      }

      final String? token = responseBody['token'];
      if (token == null) {
        return {
          'success': false,
          'message': 'Login successful, but no token received.',
        };
      }

      await _storageService.saveAuthToken(token);
      print('✅ Token saved successfully.');

      final profileResult = await getPassengerProfile();

      if (profileResult['success']) {
        print('✅ Profile fetched successfully after login.');
        return {'success': true};
      } else {
        await clearAuthToken();
        return {
          'success': false,
          'message': 'Login succeeded, but could not fetch user profile.',
        };
      }
    } catch (e) {
      // Catching the FormatException specifically
      if (e is FormatException) {
        print(
          '🚨 FORMAT EXCEPTION: Server did not return valid JSON. Most likely a 404 Not Found error.',
        );
        return {
          'success': false,
          'message': 'There was a problem connecting to the server.',
        };
      }
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> getPassengerProfile() async {
    final token = await getAuthToken();
    if (token == null) {
      return {'success': false, 'message': 'No authentication token found.'};
    }
    // Corrected Path for Profile
    final url = Uri.parse('${ApiConstants.authBaseUrl}/passengers/profile/me');
    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      final responseBody = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final String? passengerId =
            responseBody['id']?.toString() ?? responseBody['_id']?.toString();
        if (passengerId != null) {
          await _storageService.savePassengerId(passengerId);
          print('✅ Passenger ID from profile saved: $passengerId');
        } else {
          print('🚨 WARNING: Passenger ID not found in profile response.');
        }
        await _storageService.saveProfileCache(responseBody);
        return {'success': true, 'data': responseBody};
      } else if (response.statusCode == 401) {
        await clearAuthToken();
        return {
          'success': false,
          'message': 'Unauthorized. Please log in again.',
        };
      } else {
        return {
          'success': false,
          'message':
              'Failed to fetch profile. Status code: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error while fetching profile: $e',
      };
    }
  }

  // (The rest of the file is correct and does not need changes)
  // ...
  Future<Map<String, dynamic>> updatePassengerProfile({
    String? name,
    String? phone,
    String? email,
    String? password,
    List<Map<String, String>>? emergencyContacts,
  }) async {
    final token = await getAuthToken();
    if (token == null) {
      return {
        'success': false,
        'message': 'No authentication token found. Please log in.',
      };
    }
    final url = Uri.parse('${ApiConstants.authBaseUrl}/passengers/profile/me');
    final Map<String, dynamic> body = {};
    if (name != null && name.isNotEmpty) body['name'] = name;
    if (phone != null && phone.isNotEmpty) body['phone'] = phone;
    if (email != null && email.isNotEmpty) body['email'] = email;
    if (password != null && password.isNotEmpty) body['password'] = password;
    if (emergencyContacts != null) {
      body['emergencyContacts'] = jsonEncode(emergencyContacts);
    }
    if (body.isEmpty) {
      return {'success': false, 'message': 'No data provided for update.'};
    }
    try {
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      final responseBody = jsonDecode(response.body);
      if (response.statusCode == 200) {
        await getPassengerProfile();
        return {'success': true, 'data': responseBody};
      } else {
        return {
          'success': false,
          'message': responseBody['message'] ?? 'Failed to update profile.',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> rateDriver({
    required int driverId,
    required double rating,
    String? comment,
  }) async {
    final token = await getAuthToken();
    if (token == null) {
      return {
        'success': false,
        'message': 'No authentication token found. Please log in.',
      };
    }
    final url = Uri.parse(
      '${ApiConstants.authBaseUrl}/passengers/rate-driver/$driverId',
    );
    final Map<String, dynamic> body = {'rating': rating};
    if (comment != null && comment.isNotEmpty) body['comment'] = comment;
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      final responseBody = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        await getPassengerProfile();
        return {
          'success': true,
          'data': responseBody,
          'message':
              responseBody['message'] ?? 'Rating submitted successfully!',
        };
      } else if (response.statusCode == 401) {
        await clearAuthToken();
        return {
          'success': false,
          'message': 'Unauthorized. Please log in again.',
        };
      } else {
        return {
          'success': false,
          'message': responseBody['message'] ?? 'Failed to submit rating.',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network error: $e'};
    }
  }
}
