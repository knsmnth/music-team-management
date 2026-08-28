import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';

void main() {
  group('Event Confirmation Badge & Status Logic Tests', () {
    final pastor = UserProfile(
      id: 'user_pastor',
      name: 'Pastor Alex',
      email: 'alex@worship.org',
      roles: {TeamRole.pastor},
    );

    final singer1 = UserProfile(
      id: 'user_singer1',
      name: 'Ryan Smith',
      email: 'ryan@worship.org',
      roles: {TeamRole.singer},
    );

    final singer2 = UserProfile(
      id: 'user_singer2',
      name: 'Alex Morgan',
      email: 'alex.m@worship.org',
      roles: {TeamRole.singer},
    );

    final keyboardist = UserProfile(
      id: 'user_keyboard',
      name: 'Sarah Smith',
      email: 'sarah@worship.org',
      roles: {TeamRole.keyboardist},
    );

    test('Event is NOT confirmed when only some team members have confirmed', () {
      final event = Event(
        id: 'event_001',
        title: 'Sunday Morning Service',
        dateTime: DateTime(2026, 8, 30, 9, 0),
        location: 'Main Sanctuary',
        status: 'Scheduled',
        assignedMembers: {
          TeamRole.pastor: [pastor],
          TeamRole.singer: [singer1, singer2],
          TeamRole.keyboardist: [keyboardist],
        },
        // Only Pastor Alex has confirmed
        confirmedUserIds: {'user_pastor'},
      );

      expect(event.isConfirmed, isFalse);
      expect(event.effectiveStatus, equals('Pending (1/4)'));
    });

    test('Event is Confirmed ONLY when ALL assigned team role members have confirmed', () {
      final event = Event(
        id: 'event_001',
        title: 'Sunday Morning Service',
        dateTime: DateTime(2026, 8, 30, 9, 0),
        location: 'Main Sanctuary',
        status: 'Scheduled',
        assignedMembers: {
          TeamRole.pastor: [pastor],
          TeamRole.singer: [singer1, singer2],
          TeamRole.keyboardist: [keyboardist],
        },
        // All 4 assigned members have confirmed
        confirmedUserIds: {'user_pastor', 'user_singer1', 'user_singer2', 'user_keyboard'},
      );

      expect(event.isConfirmed, isTrue);
      expect(event.effectiveStatus, equals('Confirmed'));
    });

    test('Event is NOT confirmed and shows Action Required if any assigned member declines', () {
      final event = Event(
        id: 'event_001',
        title: 'Sunday Morning Service',
        dateTime: DateTime(2026, 8, 30, 9, 0),
        location: 'Main Sanctuary',
        status: 'Scheduled',
        assignedMembers: {
          TeamRole.pastor: [pastor],
          TeamRole.singer: [singer1, singer2],
          TeamRole.keyboardist: [keyboardist],
        },
        confirmedUserIds: {'user_pastor', 'user_singer1', 'user_keyboard'},
        declinedUserIds: {'user_singer2'}, // Alex Morgan declined
      );

      expect(event.isConfirmed, isFalse);
      expect(event.effectiveStatus, equals('Action Required'));
    });
  });
}
