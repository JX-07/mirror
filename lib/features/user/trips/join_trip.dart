import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kakitravel/core/services/trip_service.dart';
import 'package:kakitravel/core/services/auth_service.dart';

class JoinTrip extends StatefulWidget {
  final String token;
  const JoinTrip({super.key, required this.token});

  @override
  State<JoinTrip> createState() => _JoinTripState();
}

class _JoinTripState extends State<JoinTrip> {
  bool _isProcessing = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _handleJoin();
  }

  Future<void> _handleJoin() async {
    //let it load a bit first
    await Future.delayed(Duration.zero);

    final String? userId = AuthService.currentUserId;

    if (userId == null) {
      if (mounted) context.pushReplacement('/login');
      return;
    }

    try {
      // 1. Find trip by invite_token
      final trip = await TripService.getTripByToken(widget.token);
      if (trip == null) {
        setState(() {
          _isProcessing = false;
          _errorMessage = 'Invalid or expired invitation link.';
        });
        return;
      }

      final dynamic tripId = trip['id'];
      final dynamic creatorId = trip['user']; // Changed from 'owner' to match your schema

      // 2. If User is the Creator/Owner, just enter the trip
      if (creatorId.toString() == userId.toString()) {
        if (mounted) context.pushReplacement('/itinerary/$tripId');
        return;
      }

      // 3. Attempt to add member directly
      // Because of your Composite Key, if they exist, this will fail
      // and we can catch that specific error.
      try {
        await TripService.addMember(userId, tripId, 'Editor');
      } catch (e) {
        // Check if the error is "Unique Constraint Violation" (User already in trip)
        // Usually, Supabase/Postgrest error codes contain '23505'
        if (e.toString().contains('23505')) {
          debugPrint('User already a member, redirecting...');
        } else {
          rethrow; // It's a real error (connection, etc.)
        }
      }

      // 4. Final Redirect
      if (mounted) {
        context.pushReplacement('/itinerary/$tripId');
      }

    } catch (e) {
      debugPrint('Error joining trip: $e');
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _errorMessage = 'An error occurred: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: _isProcessing 
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text('Joining trip...', style: Theme.of(context).textTheme.bodyLarge),
              ],
            )
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline_rounded, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage ?? 'Failed to join trip',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => context.go('/'),
                    child: const Text('Go Home'),
                  ),
                ],
              ),
            ),
      ),
    );
  }
}
