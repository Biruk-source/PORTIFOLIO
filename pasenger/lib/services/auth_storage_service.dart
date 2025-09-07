// lib/services/auth_storage_service.dart
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// This class is the ONLY part of your app that directly interacts with secure storage.
/// Its single responsibility is to safely store and retrieve sensitive user credentials
/// using the device's hardware-backed Keychain (iOS) or Keystore (Android).
class AuthStorageService {
  final _secureStorage = const FlutterSecureStorage();

  // Using static const keys prevents typos when accessing storage.
  static const _authTokenKey = 'authToken';
  static const _passengerIdKey = 'passengerId';
  static const _cachedProfileKey = 'cachedPassengerProfile';

  // --- Token Management ---
  Future<void> saveAuthToken(String token) async {
    await _secureStorage.write(key: _authTokenKey, value: token);
  }

  Future<String?> getAuthToken() async {
    return await _secureStorage.read(key: _authTokenKey);
  }

  // --- Passenger ID Management ---
  Future<void> savePassengerId(String id) async {
    await _secureStorage.write(key: _passengerIdKey, value: id);
  }

  Future<String?> getPassengerId() async {
    return await _secureStorage.read(key: _passengerIdKey);
  }

  // --- Profile Caching Management ---
  Future<void> saveProfileCache(Map<String, dynamic> profileData) async {
    // Exclude fields that change frequently and are not needed for display
    final Map<String, dynamic> cacheableProfile = Map.from(profileData);
    cacheableProfile.remove('wallet');
    cacheableProfile.remove('rating');
    cacheableProfile.remove('ratingCount');

    await _secureStorage.write(
      key: _cachedProfileKey,
      value: jsonEncode(cacheableProfile),
    );
  }

  Future<Map<String, dynamic>?> getCachedProfile() async {
    final cachedData = await _secureStorage.read(key: _cachedProfileKey);
    if (cachedData != null) {
      return jsonDecode(cachedData);
    }
    return null;
  }

  /// Securely deletes all authentication data from the device. Essential for logout.
  Future<void> clearAllAuthData() async {
    await _secureStorage.delete(key: _authTokenKey);
    await _secureStorage.delete(key: _passengerIdKey);
    await _secureStorage.delete(key: _cachedProfileKey);
  }
}
