// lib/models/vehicle_type.dart
import 'package:flutter/material.dart';

class VehicleType {
  final String name;
  final IconData icon;

  VehicleType({required this.name, required this.icon});

  // New constructor to handle the simple string from the API
  factory VehicleType.fromName(String name) {
    return VehicleType(name: name, icon: _getIconForVehicle(name));
  }

  static IconData _getIconForVehicle(String? name) {
    switch (name?.toLowerCase()) {
      case 'mini':
        return Icons.directions_car;
      case 'sedan':
        return Icons.local_taxi;
      case 'van':
        return Icons.airport_shuttle; // Updated for 'van'
      default:
        return Icons.directions_car_filled;
    }
  }
}
