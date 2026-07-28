class DummyCalendarAssignment {
  final String role;
  final String name;
  final String status; // 'Confirmed', 'Pending', 'Unassigned'
  final bool isUnassigned;

  const DummyCalendarAssignment({
    required this.role,
    required this.name,
    required this.status,
    this.isUnassigned = false,
  });
}

class DummyCalendarData {
  static const String monthYearLabel = 'August 2026';

  static final List<DateTime> calendarDays = List.generate(
    31,
    (index) => DateTime(2026, 8, index + 1),
  );

  static const String selectedEventTitle = 'Sunday Morning Service';
  static const String selectedEventTime = '9:00 AM - 11:30 AM';
  static const String selectedEventLocation = 'Main Sanctuary';

  static const List<DummyCalendarAssignment> teamAssignments = [
    DummyCalendarAssignment(
      role: 'Song Leader',
      name: 'Alex Morgan',
      status: 'Confirmed',
    ),
    DummyCalendarAssignment(
      role: 'Backup Singers',
      name: 'Jessica Taylor & Ryan Smith',
      status: 'Confirmed',
    ),
    DummyCalendarAssignment(
      role: 'Keyboardist',
      name: 'Sarah Jenkins',
      status: 'Confirmed',
    ),
    DummyCalendarAssignment(
      role: 'Acoustic Guitar',
      name: 'Alex Morgan',
      status: 'Confirmed',
    ),
    DummyCalendarAssignment(
      role: 'Electric Guitar',
      name: 'David Chen',
      status: 'Pending',
    ),
    DummyCalendarAssignment(
      role: 'Bassist',
      name: 'Michael Brown',
      status: 'Pending',
    ),
    DummyCalendarAssignment(
      role: 'Drummer',
      name: 'Unassigned',
      status: 'Unassigned',
      isUnassigned: true,
    ),
  ];
}
