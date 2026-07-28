import 'package:flutter_riverpod/flutter_riverpod.dart';

class RoleAssignment {
  final String id;
  final String role;
  final String name;
  final String userId;
  final bool isConfirmed; // false: Blue Pending, true: Green Confirmed
  final bool isUnassigned;

  const RoleAssignment({
    required this.id,
    required this.role,
    required this.name,
    required this.userId,
    this.isConfirmed = false,
    this.isUnassigned = false,
  });

  RoleAssignment copyWith({
    String? id,
    String? role,
    String? name,
    String? userId,
    bool? isConfirmed,
    bool? isUnassigned,
  }) {
    return RoleAssignment(
      id: id ?? this.id,
      role: role ?? this.role,
      name: name ?? this.name,
      userId: userId ?? this.userId,
      isConfirmed: isConfirmed ?? this.isConfirmed,
      isUnassigned: isUnassigned ?? this.isUnassigned,
    );
  }
}

class CalendarAssignmentsNotifier extends Notifier<List<RoleAssignment>> {
  @override
  List<RoleAssignment> build() {
    return const [
      RoleAssignment(
        id: 'assign_001',
        role: 'Song Leader',
        name: 'Alex Morgan',
        userId: 'user_wl_02',
        isConfirmed: true,
      ),
      RoleAssignment(
        id: 'assign_002',
        role: 'Backup Singers',
        name: 'Jessica Taylor & Ryan Smith',
        userId: 'user_std_04',
        isConfirmed: true,
      ),
      RoleAssignment(
        id: 'assign_003',
        role: 'Keyboardist',
        name: 'Sarah Smith',
        userId: 'user_wl_02',
        isConfirmed: false, // Blue Pending
      ),
      RoleAssignment(
        id: 'assign_004',
        role: 'Acoustic Guitar',
        name: 'Pastor Alex',
        userId: 'user_md_01',
        isConfirmed: true,
      ),
      RoleAssignment(
        id: 'assign_005',
        role: 'Electric Guitar',
        name: 'David Chen',
        userId: 'user_std_05',
        isConfirmed: false, // Blue Pending
      ),
      RoleAssignment(
        id: 'assign_006',
        role: 'Bassist',
        name: 'Michael Brown',
        userId: 'user_std_06',
        isConfirmed: false, // Blue Pending
      ),
      RoleAssignment(
        id: 'assign_007',
        role: 'Drummer',
        name: 'Unassigned',
        userId: '',
        isUnassigned: true,
      ),
    ];
  }

  /// Transition role assignment from Blue Pending (isConfirmed: false) to Green Confirmed (isConfirmed: true)
  void confirmAssignment(String assignmentId) {
    state = [
      for (final item in state)
        if (item.id == assignmentId)
          item.copyWith(isConfirmed: true)
        else
          item
    ];
  }

  /// Assign a user profile to an unassigned role (starts in Blue Pending state)
  void assignUserToRole(String assignmentId, String userName, String userId) {
    state = [
      for (final item in state)
        if (item.id == assignmentId)
          item.copyWith(
            name: userName,
            userId: userId,
            isConfirmed: false,
            isUnassigned: false,
          )
        else
          item
    ];
  }
}

final calendarAssignmentsProvider =
    NotifierProvider<CalendarAssignmentsNotifier, List<RoleAssignment>>(
  CalendarAssignmentsNotifier.new,
);
