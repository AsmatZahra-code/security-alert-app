import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:safestep/core/constants/app_colors.dart';
import 'package:safestep/providers/auth_provider.dart';
import 'alert_details.dart';

/// =======================
/// MAIN HISTORY PAGE
/// =======================
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('History'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.secondary,
          labelColor: AppColors.secondary,
          unselectedLabelColor: AppColors.textSecondary,
          tabs: const [
            Tab(text: 'My History'),
            Tab(text: 'Contact History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          MyHistoryPage(),
          ConnectedContactHistoryPage(),
        ],
      ),
    );
  }
}

/// =======================
/// MY HISTORY (FIRESTORE)
/// =======================
class MyHistoryPage extends ConsumerWidget {
  const MyHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsyncValue = ref.watch(userStreamProvider);

    return userAsyncValue.when(
      data: (user) {
        if (user?.documentRef == null) {
          return const Center(child: Text('No user data available.'));
        }

        return StreamBuilder<QuerySnapshot>(
          stream: user!.documentRef.collection('alerts').snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final docs = snapshot.data!.docs;

            if (docs.isEmpty) {
              return const Center(child: Text('No alerts found.'));
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final document = docs[index];
                final data = document.data() as Map<String, dynamic>;

                final alertDuration =
                    data['alert_duration'] as Map<String, dynamic>? ?? {};

                final start =
                alertDuration['alert_start'] as Timestamp;

                final end =
                alertDuration['alert_end'] as Timestamp?;

                final duration = end != null
                    ? end.toDate().difference(start.toDate())
                    : Duration.zero;

                final formattedDate =
                DateFormat('d MMM yyyy, h:mm a').format(start.toDate());

                return HistoryItem(
                  title: '${data['type'].toString().toUpperCase()} triggered',
                  date: formattedDate,
                  duration: _formatDuration(duration),
                  titleColor: Colors.red,
                  document: document,
                );
              },
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');

    if (duration.inDays > 0) {
      return '${twoDigits(duration.inDays)}d '
          '${twoDigits(duration.inHours.remainder(24))}h '
          '${twoDigits(duration.inMinutes.remainder(60))}m';
    } else if (duration.inHours > 0) {
      return '${twoDigits(duration.inHours)}h '
          '${twoDigits(duration.inMinutes.remainder(60))}m';
    } else {
      return '${twoDigits(duration.inMinutes.remainder(60))}m';
    }
  }
}

/// =======================
/// CONTACT HISTORY (STATIC)
/// =======================
class ConnectedContactHistoryPage extends StatelessWidget {
  const ConnectedContactHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        ConnectedContactHistoryItem(
          name: 'Binita Sarker',
          action: 'SOS alert',
          date: '3 June 2024, 1:20 AM',
          duration: 'Lasted 30 min',
          actionColor: Colors.red,
        ),
        ConnectedContactHistoryItem(
          name: 'Faria Islam',
          action: 'Track Me',
          date: '12 Jan 2024, 12:30 PM',
          duration: 'Lasted 1 hour',
          actionColor: Color(0xFF0000CD),
        ),
      ],
    );
  }
}

/// =======================
/// HISTORY ITEM CARD
/// =======================
class HistoryItem extends StatelessWidget {
  final String title;
  final String date;
  final String duration;
  final Color titleColor;
  final DocumentSnapshot document;

  const HistoryItem({
    super.key,
    required this.title,
    required this.date,
    required this.duration,
    required this.titleColor,
    required this.document,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(
          title,
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.bold,
            fontFamily: 'Poppins',
          ),
        ),
        subtitle: Text(
          '$date\n$duration',
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.launch_rounded),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AlertDetails(document: document),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// =======================
/// CONTACT HISTORY ITEM
/// =======================
class ConnectedContactHistoryItem extends StatelessWidget {
  final String name;
  final String action;
  final String date;
  final String duration;
  final Color actionColor;

  const ConnectedContactHistoryItem({
    super.key,
    required this.name,
    required this.action,
    required this.date,
    required this.duration,
    required this.actionColor,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          backgroundImage: AssetImage('assets/placeholders/profile.png'),
        ),
        title: RichText(
          text: TextSpan(
            style: const TextStyle(fontFamily: 'Poppins'),
            children: [
              TextSpan(
                text: '$name triggered ',
                style: const TextStyle(color: Colors.black),
              ),
              TextSpan(
                text: action,
                style: TextStyle(
                  color: actionColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        subtitle: Text(
          '$date\n$duration',
          style: const TextStyle(fontFamily: 'Poppins'),
        ),
      ),
    );
  }
}