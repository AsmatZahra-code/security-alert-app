import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:safestep/data/models/emergency_contact_model.dart';
import '../../providers/auth_provider.dart';

class ContactsFetcher extends ConsumerStatefulWidget {
  const ContactsFetcher({super.key});

  @override
  ConsumerState<ContactsFetcher> createState() => _ContactsFetcherState();
}

class _ContactsFetcherState extends ConsumerState<ContactsFetcher> {
  List<Contact> _contacts = [];
  List<Contact> _filteredContacts = [];
  final TextEditingController _searchController = TextEditingController();

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadContacts();
    _searchController.addListener(_filterContacts);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    final granted = await Permission.contacts.request();

    if (!granted.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Contacts permission denied')),
        );
      }
      return;
    }

    try {
      final fetched = await FlutterContacts.getContacts(
        withProperties: true,
        withPhoto: true,
      );

      setState(() {
        _contacts = fetched;
        _filteredContacts = fetched;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load contacts: $e')),
        );
      }
    }
  }

  void _filterContacts() {
    final query = _searchController.text.toLowerCase();

    setState(() {
      _filteredContacts = _contacts.where((contact) {
        final name = contact.displayName.toLowerCase();

        final number = contact.phones.isNotEmpty
            ? contact.phones.first.number.toLowerCase()
            : '';

        return name.contains(query) || number.contains(query);
      }).toList();
    });
  }

  Future<void> _addContactToFirestore(Contact contact) async {
    final prefs = await SharedPreferences.getInstance();
    final phoneNumber = prefs.getString('phoneNumber');

    if (phoneNumber == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User phone not found')),
        );
      }
      return;
    }

    final user = ref.read(userStreamProvider).value;

    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not loaded')),
        );
      }
      return;
    }

    final emergencyContact = EmergencyContact(
      name: contact.displayName,
      number: contact.phones.isNotEmpty
          ? contact.phones.first.number
          : 'No Number',
      profilePic: 'assets/placeholders/default_profile_pic.png',
    );

    try {
      await user.documentRef.update({
        'emergency_contacts':
        FieldValue.arrayUnion([emergencyContact.toFirestore()]),
      });

      if (mounted) {
        Navigator.pop(context, contact);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding contact: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Contact'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Search Contacts',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),

          Expanded(
            child: _filteredContacts.isEmpty
                ? const Center(child: Text("No contacts found"))
                : ListView.builder(
              itemCount: _filteredContacts.length,
              itemBuilder: (context, index) {
                final contact = _filteredContacts[index];

                return ListTile(
                  leading: (contact.photo != null)
                      ? CircleAvatar(
                    backgroundImage:
                    MemoryImage(contact.photo!),
                  )
                      : const CircleAvatar(
                    child: Icon(Icons.person),
                  ),
                  title: Text(contact.displayName),
                  subtitle: Text(
                    contact.phones.isNotEmpty
                        ? contact.phones.first.number
                        : 'No Number',
                  ),
                  onTap: () {
                    _addContactToFirestore(contact);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}