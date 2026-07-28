import 'package:flutter/material.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
              const CircleAvatar(
                radius: 50,
                backgroundImage: NetworkImage('https://picsum.photos/200'),
              ),
              const SizedBox(height: 16),
              Text(
                'Pastor Alex (Music Director)',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontSize: 22,
                    ),
              ),
              Text(
                'alex@church.org',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const Divider(height: 48),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'My Assigned Roles',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildRoleChip(context, 'Music Director', isPrimary: true),
                  _buildRoleChip(context, 'Acoustic Guitarist'),
                  _buildRoleChip(context, 'Worship Leader'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleChip(BuildContext context, String role, {bool isPrimary = false}) {
    final theme = Theme.of(context);
    return Chip(
      label: Text(
        role,
        style: TextStyle(
          color: isPrimary ? Colors.white : theme.primaryColor,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: isPrimary ? theme.primaryColor : theme.primaryColor.withValues(alpha: 0.1),
      side: BorderSide.none,
      shape: const StadiumBorder(),
    );
  }
}
