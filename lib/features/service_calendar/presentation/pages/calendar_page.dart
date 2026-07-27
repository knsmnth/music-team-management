import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class CalendarPage extends StatelessWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Mock events list
    final events = [
      {
        'id': '101',
        'title': 'Sunday Morning Service',
        'date': 'Aug 2, 2026',
        'location': 'Main Sanctuary'
      },
      {
        'id': '102',
        'title': 'Youth Worship Night',
        'date': 'Aug 7, 2026',
        'location': 'Chapel'
      },
      {
        'id': '103',
        'title': 'Midweek Prayer Meeting',
        'date': 'Aug 12, 2026',
        'location': 'Room 102'
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Service Calendar'),
      ),
      body: ListView.builder(
        itemCount: events.length,
        itemBuilder: (context, index) {
          final event = events[index];
          return Card(
            child: ListTile(
              title: Text(
                event['title']!,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${event['date']} • ${event['location']}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // Navigate to the event detail view
                context.go('/calendar/${event['id']}');
              },
            ),
          );
        },
      ),
    );
  }
}
