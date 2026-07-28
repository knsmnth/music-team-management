import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class EventDetailPage extends StatelessWidget {
  final String eventId;

  const EventDetailPage({
    super.key,
    required this.eventId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Event Details (ID: $eventId)'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/calendar');
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sunday Morning Service',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    'August 2, 2026 at 9:00 AM',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    'Main Sanctuary',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              const Divider(height: 32),
              Text(
                'Team Roles Assigned',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              // Dummy Roles Listing
              _buildRoleItem(context, 'Worship Leader', 'John Doe'),
              _buildRoleItem(context, 'Keyboardist', 'Sarah Smith'),
              _buildRoleItem(context, 'Bassist', 'Michael Johnson'),
              _buildRoleItem(context, 'Drummer', 'David Lee'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleItem(BuildContext context, String role, String name) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            role,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Chip(
            label: Text(name),
            backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.05),
            side: BorderSide.none,
          ),
        ],
      ),
    );
  }
}
