// lib/models/nearby_driver.dart
import 'package:google_maps_flutter/google_maps_flutter.dart';

class NearbyDriver {
  final String id;
  final String name;
  final LatLng position;
  final double? bearing;
  final String? vehicleType; // FIX: Added vehicleType property
  final bool available; // FIX: Added available property

  NearbyDriver({
    required this.id,
    required this.name,
    required this.position,
    this.bearing,
    this.vehicleType, // FIX: Added to constructor
    required this.available, // FIX: Added to constructor and made required
  });

  factory NearbyDriver.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic>? lastKnownLocation =
        json['lastKnownLocation'] as Map<String, dynamic>?;

    double latitude =
        (lastKnownLocation?['latitude'] as num?)?.toDouble() ?? 0.0;
    double longitude =
        (lastKnownLocation?['longitude'] as num?)?.toDouble() ?? 0.0;

    double? driverBearing = (json['bearing'] as num?)?.toDouble();

    // FIX: Parse new properties
    String driverName =
        json['name']?.toString() ??
        'Available Driver'; // Default name if not provided
    String? driverVehicleType = json['vehicleType']
        ?.toString(); // Parse vehicleType
    bool driverAvailable =
        json['available'] as bool? ??
        false; // Parse available, default to false

    return NearbyDriver(
      id: json['_id']?.toString() ?? '',
      name: driverName,
      position: LatLng(latitude, longitude),
      bearing: driverBearing,
      vehicleType: driverVehicleType, // FIX: Pass parsed value
      available: driverAvailable, // FIX: Pass parsed value
    );
  }
}
