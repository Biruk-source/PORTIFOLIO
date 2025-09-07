import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

class GoogleMapsService {
  final String apiKey;
  final Dio _dio = Dio();
  String _sessionToken; // Use one token per user session

  GoogleMapsService({required this.apiKey})
    // Generate a new session token each time the service is created
    : _sessionToken = const Uuid().v4();

  /// Fetches place predictions from Google based on user input.
  ///
  /// This is used for the search autocomplete feature.
  Future<List<Map<String, dynamic>>> getPlacePredictions(String input) async {
    if (input.isEmpty) {
      return [];
    }

    final String url =
        'https://maps.googleapis.com/maps/api/place/autocomplete/json';

    try {
      final response = await _dio.get(
        url,
        queryParameters: {
          'input': input,
          'key': apiKey,
          'sessiontoken': _sessionToken,
          // You can add more parameters here to bias results, e.g., 'components', 'location'
          // Example for biasing to Ethiopia:
          'components': 'country:ET',
        },
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['status'] == 'OK') {
          // Return the list of predictions
          return List<Map<String, dynamic>>.from(data['predictions']);
        } else {
          print('Google Places API Error: ${data['error_message']}');
          return [];
        }
      } else {
        print('HTTP Error fetching predictions: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('Error fetching place predictions: $e');
      return [];
    }
  }

  /// Fetches the detailed information, including coordinates (lat/lng), for a specific place.
  ///
  /// [placeId] is obtained from one of the predictions from the autocomplete search.
  Future<Map<String, dynamic>?> getPlaceDetails(String placeId) async {
    final String url =
        'https://maps.googleapis.com/maps/api/place/details/json';

    try {
      final response = await _dio.get(
        url,
        queryParameters: {
          'place_id': placeId,
          'key': apiKey,
          'sessiontoken': _sessionToken,
          // Requesting only the 'geometry' field which contains the location
          'fields': 'geometry',
        },
      );

      // After getting details, the session token is consumed and should be renewed.
      _sessionToken = const Uuid().v4();

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['status'] == 'OK') {
          return data['result'];
        } else {
          print('Google Place Details API Error: ${data['error_message']}');
          return null;
        }
      } else {
        print('HTTP Error fetching place details: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error fetching place details: $e');
      _sessionToken = const Uuid().v4(); // Also renew token on error
      return null;
    }
  }
}
