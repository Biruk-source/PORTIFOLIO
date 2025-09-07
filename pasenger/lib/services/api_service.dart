// lib/services/api_service.dart
import 'package:dio/dio.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/nearby_driver.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
import '../models/vehicle_type.dart';

class ApiService {
  final Dio _dio = Dio();
  final AuthService _authService = AuthService();

  ApiService() {
    _dio.options.baseUrl = ApiConstants.bookingsBaseUrl;

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _authService.getAuthToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          print("ApiService Error: ${e.response?.statusCode} - ${e.message}");
          if (e.response != null) {
            print("Error data: ${e.response?.data}");
          }
          return handler.next(e);
        },
      ),
    );
  }

  // --- NEW METHOD TO CHECK BOOKING STATUS ---
  Future<Map<String, dynamic>?> getBookingDetails(String bookingId) async {
    try {
      final response = await _dio.get('/bookings/$bookingId');
      return response.data;
    } catch (e) {
      print("Error fetching booking details for ID $bookingId: $e");
      return null;
    }
  }

  Future<List<VehicleType>> getVehicleTypes() async {
    try {
      final response = await _dio.get('/bookings/vehicle/types');
      if (response.data is List) {
        return (response.data as List).map((typeName) {
          return VehicleType.fromName(typeName);
        }).toList();
      }
      return [];
    } catch (e) {
      print("Error fetching vehicle types: $e");
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> createBooking({
    // It requires the passengerId to be passed in now
    required String passengerId,
    required LatLng pickup,
    required LatLng dropoff,
    required String vehicleType,
    required int durationMinutes,
    int waitingMinutes = 3,
    String paymentMethod = "card",
  }) async {
    try {
      final response = await _dio.post(
        '/bookings',
        data: {
          "passengerId": passengerId,
          "vehicleType": vehicleType,
          "pickup": {
            "latitude": pickup.latitude,
            "longitude": pickup.longitude,
          },
          "dropoff": {
            "latitude": dropoff.latitude,
            "longitude": dropoff.longitude,
          },
          "durationMinutes": durationMinutes,
          "waitingMinutes": waitingMinutes,
          "paymentMethod": paymentMethod,
        },
      );
      return response.data;
    } catch (e) {
      print("Error creating booking: $e");
      return null;
    }
  }

  Future<List<NearbyDriver>> getAvailableDrivers(
    LatLng userLocation, {
    required double radiusKm,
  }) async {
    try {
      final response = await _dio.get(
        '/drivers/available',
        queryParameters: {
          'latitude': userLocation.latitude,
          'longitude': userLocation.longitude,
          'radiusKm': radiusKm,
        },
      );
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .map((driverJson) => NearbyDriver.fromJson(driverJson))
            .toList();
      }
      return [];
    } catch (e) {
      print("Error fetching available drivers: $e");
      return [];
    }
  }
}
