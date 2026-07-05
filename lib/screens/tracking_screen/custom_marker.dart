import 'package:flutter/material.dart';

class CustomMarker {
  /// In flutter_map, markers are standard Widgets. 
  /// This builds a teardrop marker with the user's profile picture inside.
  Widget buildTeardropMarker({required String imageUrl, required Color color}) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Marker Pin Icon
        Icon(Icons.location_on, size: 55, color: color),
        // Profile Picture inside the pin
        Positioned(
          top: 5,
          child: CircleAvatar(
            radius: 16,
            backgroundColor: Colors.white,
            child: CircleAvatar(
              radius: 14,
              backgroundImage: (imageUrl.startsWith('http') || imageUrl.startsWith('https'))
                  ? NetworkImage(imageUrl)
                  : AssetImage(imageUrl.isEmpty ? 'assets/placeholders/profile.png' : imageUrl) as ImageProvider,
            ),
          ),
        ),
      ],
    );
  }

  /// Builds a simple warning icon for dangerous areas
  Widget buildDangerMarker() {
    return const Icon(
      Icons.warning_rounded,
      color: Colors.red,
      size: 40,
    );
  }
}
