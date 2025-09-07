// lib/widgets/rate_driver_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart'; // Add to pubspec.yaml
import '../services/auth_service.dart';

Future<void> showRateDriverDialog(BuildContext context, int driverId) async {
  final AuthService authService = AuthService();
  double initialRating = 3.0; // Default rating
  TextEditingController commentController = TextEditingController();
  bool _isSendingRating = false;

  await showDialog(
    context: context,
    builder: (BuildContext dialogContext) {
      return StatefulBuilder(
        // Use StatefulBuilder to update dialog state
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Rate Your Driver'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RatingBar.builder(
                  initialRating: initialRating,
                  minRating: 1,
                  direction: Axis.horizontal,
                  allowHalfRating: true,
                  itemCount: 5,
                  itemPadding: const EdgeInsets.symmetric(horizontal: 4.0),
                  itemBuilder: (context, _) =>
                      const Icon(Icons.star, color: Colors.amber),
                  onRatingUpdate: (rating) {
                    setState(() {
                      initialRating = rating;
                    });
                  },
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: commentController,
                  decoration: const InputDecoration(
                    labelText: 'Comment (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: _isSendingRating
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              _isSendingRating
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: () async {
                        setState(() {
                          _isSendingRating = true;
                        });

                        final result = await authService.rateDriver(
                          driverId: driverId,
                          rating: initialRating,
                          comment: commentController.text.isNotEmpty
                              ? commentController.text
                              : null,
                        );

                        setState(() {
                          _isSendingRating = false;
                        });

                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(content: Text(result['message'])),
                        );

                        if (result['success']) {
                          Navigator.of(
                            dialogContext,
                          ).pop(); // Close dialog on success
                        }
                      },
                      child: const Text('Submit Rating'),
                    ),
            ],
          );
        },
      );
    },
  );
}
