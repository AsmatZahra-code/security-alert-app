import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:safestep/data/models/emergency_contact_model.dart';
import 'package:safestep/data/models/user_model.dart';
import 'package:safestep/providers/auth_provider.dart';

import 'package:safestep/widgets/custom_widgets/contacts_fetcher_widget.dart';
import 'package:safestep/widgets/templates/template.dart';

class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key});

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> {
  @override
  Widget build(BuildContext context) {
    // We watch the userStreamProvider which correctly reacts to the phone number state
    final userAsyncValue = ref.watch(userStreamProvider);

    return SettingsTemplate(
      child: userAsyncValue.when(
        data: (user) {
          if (user == null) {
            return const Center(
              child: Text('User data not found'),
            );
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// HEADER
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Icon(Icons.arrow_back_ios),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'My Close Contacts',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                /// CONTACTS LIST
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.45,
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    physics: const ClampingScrollPhysics(),
                    itemCount: user.emergencyContacts.length + 1,
                    itemBuilder: (context, index) {
                      if (index == user.emergencyContacts.length) {
                        return addContactTile(context, user);
                      }

                      return contactTile(
                        context,
                        user,
                        user.emergencyContacts[index],
                        'assets/placeholders/profile.png',
                      );
                    },
                  ),
                ),

                const SizedBox(height: 5),

                /// HELPLINES TITLE
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.0),
                  child: Center(
                    child: Text(
                      'Helplines',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),

                /// NATIONAL HOTLINE
                _buildHelplineCard(
                  title: 'National Emergency Hotline Number',
                  buttonText: 'CALL 9999',
                  number: '9999',
                ),

                const SizedBox(height: 8),

                /// WOMEN HELPLINE
                _buildHelplineCard(
                  title: 'Government Helpline Number for Violence Against Women',
                  buttonText: 'CALL 1099',
                  number: '1099',
                ),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (e, stack) => Center(
          child: Text('Error: $e'),
        ),
      ),
    );
  }

  /// HELPLINE CARD
  Widget _buildHelplineCard({
    required String title,
    required String buttonText,
    required String number,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Container(
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8.0),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 2.0,
              spreadRadius: 1.0,
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.0,
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                minimumSize: const Size(double.infinity, 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
              onPressed: () async {
                await FlutterPhoneDirectCaller.callNumber(number);
              },
              child: Text(
                buttonText,
                style: const TextStyle(
                  fontSize: 16.0,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// CONTACT TILE
  Widget contactTile(
      BuildContext context,
      User user,
      EmergencyContact contact,
      String imagePath,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          CircleAvatar(
            backgroundImage: AssetImage(imagePath),
            radius: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contact.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  contact.number,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {
              showMenu(
                context: context,
                position: const RelativeRect.fromLTRB(100, 350, 0, 0),
                items: const [
                  PopupMenuItem(
                    value: 'remove',
                    child: Text('Remove Contact'),
                  ),
                ],
              ).then((value) {
                if (value == 'remove') {
                  _removeContact(context, user, contact);
                }
              });
            },
          ),
        ],
      ),
    );
  }

  /// REMOVE CONTACT
  Future<void> _removeContact(
      BuildContext context,
      User user,
      EmergencyContact contact,
      ) async {
    try {
      await user.documentRef.update({
        'emergency_contacts': FieldValue.arrayRemove([
          contact.toFirestore(),
        ]),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contact removed successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to remove contact: $e')),
      );
    }
  }

  /// ADD CONTACT TILE
  Widget addContactTile(BuildContext context, User user) {
    final bool isMaxContacts = user.emergencyContacts.length >= 5;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: InkWell(
        onTap: isMaxContacts
            ? null
            : () async {
          final Contact? selectedContact = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ContactsFetcher(),
            ),
          );

          if (selectedContact == null || !mounted) return;

          final String phoneNumber = selectedContact.phones.isNotEmpty
              ? selectedContact.phones.first.number
              : 'Unknown';

          final emergencyContact = EmergencyContact(
            name: selectedContact.displayName,
            number: phoneNumber,
            profilePic: 'assets/placeholders/default_profile_pic.png',
          );

          try {
            await user.documentRef.update({
              'emergency_contacts': FieldValue.arrayUnion([
                emergencyContact.toFirestore(),
              ]),
            });
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Contact added successfully')),
              );
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to add contact: $e')),
              );
            }
          }
        },
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: isMaxContacts ? Colors.grey.shade300 : Colors.red,
              radius: 28,
              child: Icon(
                Icons.add,
                color: isMaxContacts ? Colors.black45 : Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMaxContacts ? 'Max Contacts Reached' : 'Add Contact',
                  style: TextStyle(
                    fontSize: 16,
                    color: isMaxContacts ? Colors.grey : Colors.black,
                  ),
                ),
                const Text(
                  'Max. 5 contacts',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
