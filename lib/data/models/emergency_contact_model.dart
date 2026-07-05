class EmergencyContact {
  final String name;
  final String number;
  final String profilePic;

  EmergencyContact({
    required this.name,
    required this.number,
    required this.profilePic,
  });

  // Converts the object into a format Firebase understands
  Map<String, dynamic> toFirestore() {
    return {
      'emergency_contact_name': name,
      'emergency_contact_number': number,
      'emergency_contact_profile_pic': profilePic,
    };
  }

  // Creates an EmergencyContact from a Firebase document
  factory EmergencyContact.fromFirestore(Map<String, dynamic> data) {
    // Use a local asset or a generic placeholder instead of a hardcoded external link
    const String defaultPic = 'assets/placeholders/default_profile_pic.png';

    return EmergencyContact(
      name: data['emergency_contact_name']?.toString() ?? '',
      number: data['emergency_contact_number']?.toString() ?? '',
      profilePic: (data['emergency_contact_profile_pic'] as String?)?.isNotEmpty == true
          ? data['emergency_contact_profile_pic']
          : defaultPic,
    );
  }
}