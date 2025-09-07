// lib/screens/home_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:dio/dio.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';

import '../widgets/app_drawer.dart';
import '../screens/search_screen.dart';
import '../services/auth_service.dart';
import 'passenger_login_screen.dart';
import '../services/api_service.dart';
import 'edit_profile_screen.dart';
import '../utils/constants.dart';
import '../utils/map_style.dart';
import '../models/vehicle_type.dart';
// import '../models/pricing_rule.dart'; // No longer needed
import '../models/nearby_driver.dart';
import '../widgets/rate_driver_dialog.dart';

enum MapState { discovery, planning }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final Completer<GoogleMapController> _mapController =
      Completer<GoogleMapController>();
  final Dio _googleDirectionsDio = Dio();
  final AuthService _authService = AuthService();
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? _passengerProfile;
  bool _isLoadingProfile = false;
  MapState _currentMapState = MapState.discovery;
  MapType _currentMapType = MapType.normal;
  LatLng? _startPoint;
  LatLng? _destinationPoint;
  bool _isMapLoading = true;
  Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  List<NearbyDriver> _nearbyDrivers = [];
  BitmapDescriptor? _carIcon;
  double _draggableSheetInitialSize = 0.35;
  String _estimatedTime = "";
  String _estimatedDistance = "";
  int _selectedRideOptionIndex = 0;
  List<VehicleType> _vehicleTypes = [];
  // List<PricingRule> _pricingRules = []; // REMOVED
  bool _isLoadingRideOptions = false;
  bool _isBooking = false;
  String? _rideOptionsError;
  static const LatLng _addisAbabaCenter = LatLng(9.02497, 38.74689);
  Timer? _driverLocationTimer;
  double _searchRadiusKm = 20.0;

  @override
  void initState() {
    super.initState();
    _loadCustomMarkers();
    _initializeMap();
    _loadUserProfile();
  }

  @override
  void dispose() {
    _stopDriverLocationUpdates();
    super.dispose();
  }

  // --- API CALLS AND STATE MANAGEMENT ---

  Future<void> _fetchVehicleTypes() async {
    setState(() => _isLoadingRideOptions = true);
    try {
      // This call now only fetches vehicle types
      final types = await _apiService.getVehicleTypes();
      if (mounted) {
        setState(() {
          _vehicleTypes = types;
          _rideOptionsError = null; // Clear any previous error
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _rideOptionsError = "Failed to load ride options. Please try again.";
        });
      }
    } finally {
      if (mounted) setState(() => _isLoadingRideOptions = false);
    }
  }

  void _planOrUpdateRoute(LatLng destination, {LatLng? start}) {
    setState(() {
      if (start != null) _startPoint = start;
      _destinationPoint = destination;
      _currentMapState = MapState.planning;
      _draggableSheetInitialSize = 0.8;
    });
    _stopDriverLocationUpdates();
    _updateMarkers();
    _getDirections();
    _fetchVehicleTypes(); // Changed from _fetchVehicleTypesAndPricing
  }

  // Simplified price calculation. Replace with real logic when you get the pricing API.
  double _calculatePrice(String vehicleType) {
    if (_estimatedDistance.isEmpty || _estimatedTime.isEmpty) return 0.0;
    try {
      final RegExp distRegex = RegExp(r'(\d*\.?\d+)');
      final distMatch = distRegex.firstMatch(_estimatedDistance);
      if (distMatch == null) return 0.0;

      double distanceValue = double.parse(distMatch.group(1)!);
      double distanceInKm = _estimatedDistance.toLowerCase().contains(' m')
          ? distanceValue / 1000.0
          : distanceValue;

      double baseFare;
      double perKm;

      // This is a temporary pricing model.
      switch (vehicleType.toLowerCase()) {
        case 'sedan':
          baseFare = 60.0;
          perKm = 25.0;
          break;
        case 'van':
          baseFare = 80.0;
          perKm = 35.0;
          break;
        case 'mini':
        default:
          baseFare = 50.0;
          perKm = 20.0;
          break;
      }

      return baseFare + (distanceInKm * perKm);
    } catch (e) {
      return 0.0;
    }
  }

  // All other functions from the previous version remain the same.
  // ... [ Paste all other functions from the last home_screen.dart I provided here ]
  // E.g., _startDriverLocationUpdates, _confirmRide, _buildUIOverlay, _buildDiscoveryPanel, etc.

  // --- WIDGETS ---

  // Important: Update the _buildRideOptionsList to use the new simple price calculation
  Widget _buildRideOptionsList() {
    if (_isLoadingRideOptions)
      return const Center(child: CircularProgressIndicator());
    if (_rideOptionsError != null)
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _rideOptionsError!,
                style: TextStyle(color: Colors.red, fontSize: 16),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _fetchVehicleTypes,
                child: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    if (_vehicleTypes.isEmpty)
      return const Center(child: Text('No available ride types found.'));

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: _vehicleTypes.length,
      itemBuilder: (context, index) {
        final ride = _vehicleTypes[index];
        final isSelected = index == _selectedRideOptionIndex;
        // USE THE NEW CALCULATION
        double price = _calculatePrice(ride.name);

        return GestureDetector(
          onTap: () => setState(() => _selectedRideOptionIndex = index),
          child: Container(
            width: 110,
            decoration: BoxDecoration(
              color: isSelected ? Colors.black : Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  ride.icon,
                  size: 36,
                  color: isSelected ? Colors.white : Colors.black,
                ),
                const SizedBox(height: 8),
                Text(
                  ride.name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white : Colors.black,
                  ),
                ),
                Text(
                  '${price.toStringAsFixed(2)} Birr',
                  style: TextStyle(
                    color: isSelected ? Colors.white70 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        );
      },
      separatorBuilder: (context, index) => const SizedBox(width: 12),
    );
  }

  // --- (Paste the rest of the unchanged home_screen.dart code here) ---
  // The following functions are unchanged from the previous version:
  void _startDriverLocationUpdates() {
    if (_driverLocationTimer == null || !_driverLocationTimer!.isActive) {
      _driverLocationTimer = Timer.periodic(const Duration(seconds: 5), (
        timer,
      ) {
        if (_currentMapState == MapState.discovery && _startPoint != null) {
          _fetchAndDisplayNearbyDrivers();
        }
      });
    }
  }

  void _stopDriverLocationUpdates() {
    _driverLocationTimer?.cancel();
    _driverLocationTimer = null;
  }

  Future<void> _loadCustomMarkers() async {
    _carIcon = await BitmapDescriptor.fromAssetImage(
      const ImageConfiguration(size: Size(64, 64)),
      'assets/images/car_icon.png',
    );
  }

  Future<void> _initializeMap() async {
    bool permissionGranted = await _requestLocationPermission();
    if (permissionGranted) {
      await _goToCurrentUserLocation();
    } else {
      await _goToDefaultLocation();
    }
  }

  Future<bool> _requestLocationPermission() async {
    var status = await Permission.location.request();
    if (status.isGranted) return true;
    if (status.isPermanentlyDenied && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location permission is required in settings.'),
          action: SnackBarAction(label: 'Settings', onPressed: openAppSettings),
        ),
      );
    }
    return false;
  }

  Future<void> _goToCurrentUserLocation() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final newPos = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() => _startPoint = newPos);
      final GoogleMapController controller = await _mapController.future;
      controller.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: newPos, zoom: 16.0),
        ),
      );
      _fetchAndDisplayNearbyDrivers();
      _startDriverLocationUpdates();
    } catch (e) {
      await _goToDefaultLocation();
    }
  }

  Future<void> _goToDefaultLocation() async {
    final GoogleMapController controller = await _mapController.future;
    controller.animateCamera(
      CameraUpdate.newCameraPosition(
        const CameraPosition(target: _addisAbabaCenter, zoom: 12.0),
      ),
    );
  }

  Future<void> _fetchAndDisplayNearbyDrivers() async {
    if (_startPoint == null) return;
    final drivers = await _apiService.getAvailableDrivers(
      _startPoint!,
      radiusKm: _searchRadiusKm,
    );
    if (mounted) {
      setState(() {
        _nearbyDrivers = drivers;
        _updateMarkers();
      });
    }
  }

  void _updateMarkers() {
    final newMarkers = <Marker>{};
    if (_carIcon != null && _currentMapState == MapState.discovery) {
      for (var driver in _nearbyDrivers) {
        newMarkers.add(
          Marker(
            markerId: MarkerId('driver-${driver.id}'),
            position: driver.position,
            icon: _carIcon!,
            rotation: driver.bearing ?? 0.0,
            anchor: const Offset(0.5, 0.8),
          ),
        );
      }
    }
    if (_currentMapState == MapState.planning) {
      if (_startPoint != null) {
        newMarkers.add(
          Marker(
            markerId: const MarkerId('startLocation'),
            position: _startPoint!,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueGreen,
            ),
          ),
        );
      }
      if (_destinationPoint != null) {
        newMarkers.add(
          Marker(
            markerId: const MarkerId('destinationLocation'),
            position: _destinationPoint!,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
          ),
        );
      }
    }
    setState(() => _markers = newMarkers);
  }

  void _resetMapState() {
    setState(() {
      _currentMapState = MapState.discovery;
      _destinationPoint = null;
      _polylines.clear();
      _draggableSheetInitialSize = 0.35;
      _estimatedDistance = "";
      _estimatedTime = "";
      _rideOptionsError = null;
      _vehicleTypes = [];
    });
    _goToCurrentUserLocation();
  }

  Future<void> _getDirections() async {
    if (_startPoint == null || _destinationPoint == null) return;
    final String url =
        'https://maps.googleapis.com/maps/api/directions/json?origin=${_startPoint!.latitude},${_startPoint!.longitude}&destination=${_destinationPoint!.latitude},${_destinationPoint!.longitude}&key=${ApiConstants.googleApiKey}';
    try {
      final response = await _googleDirectionsDio.get(url);
      if (response.statusCode == 200 &&
          response.data['status'] == 'OK' &&
          response.data['routes'].isNotEmpty) {
        var routes = response.data['routes'][0];
        var leg = routes['legs'][0];
        List<LatLng> polylineCoordinates = PolylinePoints()
            .decodePolyline(routes['overview_polyline']['points'])
            .map((p) => LatLng(p.latitude, p.longitude))
            .toList();
        if (!mounted) return;
        setState(() {
          _estimatedDistance = leg['distance']['text'];
          _estimatedTime = leg['duration']['text'];
          _polylines.clear();
          _polylines.add(
            Polyline(
              polylineId: const PolylineId('route'),
              points: polylineCoordinates,
              color: const Color.fromARGB(255, 0, 71, 171),
              width: 6,
            ),
          );
        });
        _animateCameraToFitRoute(routes['bounds']);
      }
    } catch (e) {
      debugPrint("🚨 Error fetching directions: $e");
    }
  }

  void _animateCameraToFitRoute(Map<String, dynamic> bounds) async {
    final GoogleMapController controller = await _mapController.future;
    controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(
            bounds['southwest']['lat'],
            bounds['southwest']['lng'],
          ),
          northeast: LatLng(
            bounds['northeast']['lat'],
            bounds['northeast']['lng'],
          ),
        ),
        80.0,
      ),
    );
  }

  Future<void> _confirmRide(String passengerId) async {
    if (_startPoint == null ||
        _destinationPoint == null ||
        _vehicleTypes.isEmpty)
      return;
    setState(() => _isBooking = true);
    try {
      final selectedVehicle = _vehicleTypes[_selectedRideOptionIndex];
      final durationMinutes = _parseDurationInMinutes(_estimatedTime);
      final result = await _apiService.createBooking(
        passengerId: passengerId,
        pickup: _startPoint!,
        dropoff: _destinationPoint!,
        vehicleType: selectedVehicle.name,
        durationMinutes: durationMinutes,
      );
      if (!mounted) return;
      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking created! Searching for a driver...'),
            backgroundColor: Colors.green,
          ),
        );
        _resetMapState();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to create booking. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('An error occurred: $e'),
            backgroundColor: Colors.red,
          ),
        );
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }

  void _navigateToSearchScreen({LatLng? initialStartPoint}) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SearchScreen(
          googleApiKey: ApiConstants.googleApiKey,
          initialStartPoint: initialStartPoint,
        ),
      ),
    );
    if (result != null) {
      if (result is Map<String, LatLng?>) {
        final start = result['start'];
        final end = result['end'];
        if (end != null) {
          _planOrUpdateRoute(end, start: start);
        }
      } else if (result is Map && result['action'] == 'pick_on_map') {
        _prepareToPickOnMap();
      }
    }
  }

  void _prepareToPickOnMap() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tap on the map to set your destination.'),
        duration: Duration(seconds: 4),
      ),
    );
  }

  Future<void> _loadUserProfile() async {
    setState(() => _isLoadingProfile = true);
    final cachedResult = await _authService.getCachedPassengerProfile();
    if (mounted && cachedResult != null)
      setState(() => _passengerProfile = cachedResult);
    final networkResult = await _authService.getPassengerProfile();
    if (!mounted) return;
    setState(() => _isLoadingProfile = false);
    if (networkResult['success']) {
      setState(() => _passengerProfile = networkResult['data']);
    } else if (_passengerProfile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load profile: ${networkResult['message']}'),
        ),
      );
    }
    if (networkResult['message'] == 'Unauthorized. Please log in again.') {
      _logout();
    }
  }

  Future<void> _logout() async {
    await _authService.clearAuthToken();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const PassengerLoginScreen()),
      (route) => false,
    );
  }

  Future<void> _navigateToEditProfile() async {
    if (_passengerProfile == null) return;
    final bool? profileUpdated = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            EditProfileScreen(initialProfileData: _passengerProfile!),
      ),
    );
    if (profileUpdated == true) _loadUserProfile();
  }

  void _cycleMapType() {
    setState(
      () => _currentMapType = _currentMapType == MapType.normal
          ? MapType.hybrid
          : MapType.normal,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: AppDrawer(
        passengerProfile: _passengerProfile,
        onEditProfile: _navigateToEditProfile,
        onLogout: _logout,
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: _addisAbabaCenter,
              zoom: 12,
            ),
            mapType: _currentMapType,
            onMapCreated: (GoogleMapController controller) {
              if (!_mapController.isCompleted) {
                _mapController.complete(controller);
                controller.setMapStyle(mapStyle);
                if (mounted) setState(() => _isMapLoading = false);
              }
            },
            onTap: (pos) {
              if (_currentMapState == MapState.discovery) {
                _planOrUpdateRoute(pos);
              }
            },
            markers: _markers,
            polylines: _polylines,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
          ),
          _buildUIOverlay(),
          _buildDraggableBottomPanel(),
          if (_isMapLoading || _isLoadingProfile) _buildLoadingIndicator(),
        ],
      ),
    );
  }

  Widget _buildUIOverlay() {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 15,
      left: 15,
      right: 15,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildCircularButton(
            icon: Icons.menu,
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          if (_currentMapState == MapState.planning)
            ElevatedButton.icon(
              icon: Icon(Icons.close, color: Colors.redAccent),
              label: Text(
                "Cancel Ride",
                style: TextStyle(color: Colors.redAccent),
              ),
              onPressed: _resetMapState,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          Column(
            children: [
              _buildCircularButton(
                icon: Icons.gps_fixed,
                onTap: _goToCurrentUserLocation,
              ),
              SizedBox(height: 10),
              _buildCircularButton(
                icon: Icons.layers_outlined,
                onTap: _cycleMapType,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDraggableBottomPanel() {
    return DraggableScrollableSheet(
      initialChildSize: _draggableSheetInitialSize,
      minChildSize: 0.1,
      maxChildSize: 0.8,
      expand: true,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
            boxShadow: [BoxShadow(blurRadius: 20.0, color: Colors.black26)],
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _currentMapState == MapState.discovery
                  ? _buildDiscoveryPanel()
                  : _buildPlanningPanel(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDiscoveryPanel() {
    return Padding(
      key: const ValueKey('discovery'),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            "Where to?",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            "Tap on the map or search to set your destination",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () =>
                _navigateToSearchScreen(initialStartPoint: _startPoint),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, color: Colors.grey[600]),
                  const SizedBox(width: 10),
                  const Text(
                    'Search destination',
                    style: TextStyle(fontSize: 18, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanningPanel() {
    return Padding(
      key: const ValueKey('planning'),
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildInfoChip("Time", _estimatedTime, Icons.timer_outlined),
              _buildInfoChip(
                "Distance",
                _estimatedDistance,
                Icons.directions_car_outlined,
              ),
            ],
          ),
          const Divider(height: 30),
          SizedBox(height: 100, child: _buildRideOptionsList()),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: (_isBooking || _vehicleTypes.isEmpty)
                ? null
                : () async {
                    final passengerId = await _authService.getPassengerId();
                    if (passengerId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('No passenger ID found.'),
                        ),
                      );
                      return;
                    }
                    _confirmRide(passengerId);
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: _isBooking
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text(
                    'Request Ride',
                    style: TextStyle(fontSize: 18, color: Colors.white),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.grey[700], size: 28),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        Text(
          value.isNotEmpty ? value : '...',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ],
    );
  }

  Widget _buildCircularButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 45,
        height: 45,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)],
        ),
        child: Icon(icon, color: Colors.black54),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Container(
      color: Colors.black.withOpacity(0.5),
      child: const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );
  }

  int _parseDurationInMinutes(String durationText) {
    try {
      final RegExp regex = RegExp(r'(\d+)\s*(min|mins|minute|minutes)');
      final match = regex.firstMatch(durationText.toLowerCase());
      if (match != null) return int.parse(match.group(1)!);
    } catch (e) {
      debugPrint("Could not parse duration: $e");
    }
    return 20;
  }
}
