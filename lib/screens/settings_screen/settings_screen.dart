import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:safestep/screens/settings_screen/safety_tips_screen/safety_edu.dart';
import '../../core/constants/app_colors.dart';
import 'package:safestep/core/helper_functions.dart';
import 'package:safestep/widgets/templates/template.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safestep/data/models/user_model.dart';
import 'package:safestep/providers/auth_provider.dart';
import '../profile/edit_profile_screen.dart';
import 'contacts_screen/contacts_screen.dart';
import 'history/history_screen.dart';

AppHelperFunctions appHelperFunctions = AppHelperFunctions();

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<SharedPreferences>(
      future: SharedPreferences.getInstance(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator()); 
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}')); 
        } else if (snapshot.hasData) {
          final prefs = snapshot.data!;
          final phoneNumber = prefs.getString('phoneNumber');

          if (phoneNumber == null) {
            return const Center(child: Text('Phone number not found'));
          }

          final userAsyncValue = ref.watch(userStreamProvider);

          return userAsyncValue.when(
            data: (user) {
              if (user == null) {
                return const Center(child: Text('User data not found'));
              }

              return SettingsTemplate(
                child: Column(
                  children: [
                    buildProfileContainer(context, user),
                    const SizedBox(height: 20.0),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        buildButton(context, Icons.history, 'History', () {
                          appHelperFunctions.goToScreenAndComeBack(
                              context, const HistoryPage());
                        }),
                        buildButton(context, Icons.perm_contact_calendar_rounded, 'Contacts', () {
                          appHelperFunctions.goToScreenAndComeBack(
                              context, const ContactsScreen());
                        }),
                        buildButton(context, Icons.security, 'Safety Tips', () {
                          appHelperFunctions.goToScreenAndComeBack(
                              context, SafetyTipsPage());
                        }),
                      ],
                    ),
                  ],
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, stack) => Center(child: Text('Error: $e')),
          );
        } else {
          return const Center(child: Text('Unexpected error occurred.'));
        }
      },
    );
  }

  Widget buildButton(BuildContext context, IconData icon, String text, VoidCallback onPressed) {
    return SizedBox(
      width: 100, 
      height: 100,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.all(Radius.circular(16.0)),
          border: Border.all(color: const Color(0XFFE8DCDC), width: 1.0),
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.0),
            ),
            elevation: 0,
            padding: EdgeInsets.zero,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: AppColors.primary,
                size: 36.0,
              ),
              const SizedBox(height: 8),
              Text(
                text,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w500,
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildProfileContainer(BuildContext context, User user) {
    final ImageProvider profileImage = (user.profilePic.isNotEmpty == true && user.profilePic.startsWith('http'))
        ? NetworkImage(user.profilePic)
        : const AssetImage('assets/placeholders/profile.png') as ImageProvider;

    return Container(
      height: 110.0,
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.all(Radius.circular(16.0)),
        border: Border.all(color: const Color(0XFFE8DCDC), width: 1.0),
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 35,
                backgroundColor: Colors.grey.shade200,
                backgroundImage: profileImage,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.edit,
                    color: Colors.white,
                    size: 12.0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 15.0),
          Expanded( 
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name.isNotEmpty ? user.name : 'No Name',
                  style: const TextStyle(
                    fontSize: 16.0,
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                Text(
                  user.email.isNotEmpty ? user.email : 'No Email',
                  style: const TextStyle(
                    fontSize: 12.0,
                    fontFamily: 'Poppins',
                    color: Colors.grey,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18, color: AppColors.primary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const EditProfileScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
