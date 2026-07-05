import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AlertDetails extends StatelessWidget {
  final DocumentSnapshot document;

  const AlertDetails({super.key, required this.document});

  @override
  Widget build(BuildContext context) {
    final data = document.data() as Map<String, dynamic>?;

    if (data == null) {
      return const Scaffold(
        body: Center(
          child: Text('No data found'),
        ),
      );
    }

    final alertDuration = data['alert_duration'] as Map<String, dynamic>? ?? {};
    final userLocations = data['user_locations'] as Map<String, dynamic>? ?? {};

    final Timestamp? startTimestamp = alertDuration['alert_start'] as Timestamp?;
    final Timestamp? endTimestamp = alertDuration['alert_end'] as Timestamp?;

    final DateTime startTime = startTimestamp?.toDate() ?? DateTime.now();
    final DateTime? endTime = endTimestamp?.toDate();

    final String formattedDate =
    DateFormat('d MMM yyyy, h:mm a').format(startTime);

    final Duration duration =
    endTime != null ? endTime.difference(startTime) : Duration.zero;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alert Details'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            Text(
              'Alert Type: ${(data['type'] ?? 'Unknown').toString().toUpperCase()}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            Text('Date: $formattedDate'),

            const SizedBox(height: 8),

            Text('Duration: ${_formatDuration(duration)}'),

            const SizedBox(height: 16),

            const Text(
              'Alerted Contacts:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            ...(data['alerted_contacts'] as List<dynamic>? ?? []).map(
                  (contact) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Text(
                    '${contact['alerted_contact_name'] ?? 'N/A'} '
                        '(${contact['alerted_contact_number'] ?? 'N/A'})',
                  ),
                );
              },
            ),

            const SizedBox(height: 16),

            Text(
              'User Location Start:\n'
                  'Lat: ${(userLocations['user_location_start']?.latitude ?? 0)}, '
                  'Lng: ${(userLocations['user_location_start']?.longitude ?? 0)}',
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');

    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String hours = twoDigits(duration.inHours.remainder(24));
    String days = twoDigits(duration.inDays);

    if (duration.inDays > 0) {
      return '${days}d ${hours}h ${minutes}m';
    } else if (duration.inHours > 0) {
      return '${hours}h ${minutes}m';
    } else {
      return '${minutes}m';
    }
  }
}