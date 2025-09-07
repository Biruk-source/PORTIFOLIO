// lib/screens/search_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../services/google_maps_service.dart';

// A class to hold our location data, now including coordinates.
class LocationField {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  LatLng? coordinates; // To store the LatLng of the selected place

  LocationField({
    required this.hint,
    this.coordinates,
  }) // FIX: Added coordinates to constructor
  : controller = TextEditingController(),
       focusNode = FocusNode();
}

class SearchScreen extends StatefulWidget {
  final String googleApiKey;
  // FIX: Added optional initialStartPoint
  final LatLng? initialStartPoint;
  const SearchScreen({
    super.key,
    required this.googleApiKey,
    this.initialStartPoint,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final GoogleMapsService _mapsService;
  List<Map<String, dynamic>> _predictions = [];
  Timer? _debounce;

  final List<LocationField> _locations = [];
  FocusNode? _activeFocusNode;

  @override
  void initState() {
    super.initState();
    _mapsService = GoogleMapsService(apiKey: widget.googleApiKey);
    _addInitialFields();
  }

  void _addInitialFields() {
    // Create and add listeners for the Pickup field
    final pickup = LocationField(
      hint: 'Enter pickup point',
      coordinates:
          widget.initialStartPoint, // FIX: Use initialStartPoint if provided
    );
    // If initialStartPoint is provided, set controller text to "Current Location" or similar
    if (widget.initialStartPoint != null) {
      pickup.controller.text =
          'Current Location'; // Or reverse geocode to get a readable address
    }
    _addListeners(pickup);

    // Create and add listeners for the Destination field
    final destination = LocationField(hint: 'Enter destination point');
    _addListeners(destination);

    setState(() {
      _locations.addAll([pickup, destination]);
    });
  }

  void _addListeners(LocationField field) {
    field.focusNode.addListener(() {
      if (field.focusNode.hasFocus) {
        setState(() {
          _activeFocusNode = field.focusNode;
        });
      }
    });

    field.controller.addListener(() {
      if (_activeFocusNode == field.focusNode) {
        if (_debounce?.isActive ?? false) _debounce!.cancel();
        _debounce = Timer(const Duration(milliseconds: 500), () {
          // Added debounce duration
          // FIX: Only fetch predictions if the text is not 'Current Location'
          if (field.controller.text.isNotEmpty &&
              field.controller.text != 'Current Location') {
            _fetchPredictions(field.controller.text);
          } else {
            setState(() => _predictions = []);
          }
        });
      }
    });
  }

  Future<void> _fetchPredictions(String input) async {
    final predictions = await _mapsService.getPlacePredictions(input);
    if (mounted) {
      setState(() => _predictions = predictions);
    }
  }

  // When a user selects a location from the suggestions list
  Future<void> _onPredictionTapped(Map<String, dynamic> prediction) async {
    final activeFieldIndex = _locations.indexWhere(
      (loc) => loc.focusNode == _activeFocusNode,
    );

    if (activeFieldIndex != -1) {
      final placeId = prediction['place_id'];
      if (placeId == null) return;

      final placeDetails = await _mapsService.getPlaceDetails(placeId);

      if (placeDetails == null || !mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not fetch location details.')),
        );
        return;
      }

      final geometry = placeDetails['geometry'];
      final location = geometry?['location'];

      if (location != null) {
        setState(() {
          final activeField = _locations[activeFieldIndex];
          activeField.controller.text = prediction['description'] ?? '';
          activeField.coordinates = LatLng(location['lat'], location['lng']);
          _predictions = [];
        });
        FocusScope.of(context).unfocus();
      }
    }
  }

  void _confirmRoute() {
    final startLocation = _locations.first;
    final endLocation = _locations.last;

    // We only pop if we have a destination. The start is optional (defaults to current location).
    if (endLocation.coordinates != null) {
      // FIX: Ensure startLocation.coordinates are passed back, even if it's "Current Location"
      Navigator.of(context).pop({
        'start': startLocation.coordinates,
        'end': endLocation.coordinates,
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a destination before confirming.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  void dispose() {
    for (var loc in _locations) {
      loc.controller.dispose();
      loc.focusNode.dispose();
    }
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool canConfirm = _locations.last.coordinates != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Set your route",
          style: TextStyle(color: Colors.black87),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        shadowColor: Colors.black26,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildInputFields(),
          if (_predictions.isNotEmpty)
            Expanded(
              child: Container(
                color: Colors.white,
                child: ListView.builder(
                  itemCount: _predictions.length,
                  itemBuilder: (context, index) {
                    final prediction = _predictions[index];
                    return ListTile(
                      leading: const Icon(Icons.location_on_outlined),
                      title: Text(
                        prediction['description'] ?? 'No description',
                      ),
                      onTap: () => _onPredictionTapped(prediction),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton(
          onPressed: canConfirm ? _confirmRoute : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.black,
            disabledBackgroundColor: Colors.grey[400],
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Confirm Route',
            style: TextStyle(fontSize: 18, color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildInputFields() {
    final Color iconColor = Colors.grey.shade600;

    return ListView.builder(
      shrinkWrap: true,
      itemCount: _locations.length,
      itemBuilder: (context, index) {
        final location = _locations[index];
        final isPickup = index == 0;
        final isDestination = index == _locations.length - 1;

        IconData pointIcon = Icons.location_on;
        if (isPickup) pointIcon = Icons.my_location;
        if (isDestination) pointIcon = Icons.flag;

        Widget? suffixIcon;
        // Logic to build the suffix icon(s)
        if (isDestination) {
          if (location.controller.text.isNotEmpty) {
            suffixIcon = IconButton(
              icon: const Icon(Icons.clear, size: 20),
              onPressed: () {
                location.controller.clear();
                setState(() {
                  location.coordinates = null;
                  _predictions = [];
                });
              },
            );
          } else {
            suffixIcon = IconButton(
              icon: const Icon(Icons.map_outlined),
              tooltip: 'Pick location on map',
              onPressed: () {
                // Return a signal to HomeScreen to enable map picking
                Navigator.of(context).pop({'action': 'pick_on_map'});
              },
            );
          }
        } else if (location.controller.text.isNotEmpty) {
          suffixIcon = IconButton(
            icon: const Icon(Icons.clear, size: 20),
            onPressed: () {
              location.controller.clear();
              setState(() {
                location.coordinates = null;
                _predictions = [];
              });
            },
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            children: [
              Column(
                children: [
                  if (!isPickup)
                    Container(
                      height: 20,
                      width: 2,
                      color: Colors.grey.shade300,
                    ),
                  Icon(pointIcon, color: iconColor),
                  if (!isDestination)
                    Container(
                      height: 20,
                      width: 2,
                      color: Colors.grey.shade300,
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: location.controller,
                  focusNode: location.focusNode,
                  decoration: InputDecoration(
                    hintText: location.hint,
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 10,
                    ),
                    suffixIcon: suffixIcon,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
