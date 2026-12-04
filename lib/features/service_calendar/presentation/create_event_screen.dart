import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/responsive/adaptive_modal.dart';
import '../../../core/responsive/responsive_breakpoints.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/user_avatar_view.dart';
import '../../auth/domain/providers/auth_provider.dart';
import '../../notifications/domain/providers/notification_providers.dart';
import '../../profile/domain/entities/team_role.dart';
import '../../profile/domain/entities/user_profile.dart';
import '../../profile/domain/providers/profile_provider.dart';
import '../../profile/domain/providers/team_role_provider.dart';
import '../data/repositories/event_repository_impl.dart';
import '../domain/entities/event.dart';
import '../domain/providers/calendar_state_provider.dart';

class CreateEventScreen extends ConsumerStatefulWidget {
  final DateTime? initialDate;

  const CreateEventScreen({
    super.key,
    this.initialDate,
  });

  @override
  ConsumerState<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends ConsumerState<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _locationController;

  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  bool _isSaving = false;

  // Selected assignments: Map of TeamRole -> List of UserProfile
  final Map<TeamRole, List<UserProfile>> _assignments = {
    TeamRole.worshipLeader: [],
    TeamRole.singer: [],
  };

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _locationController = TextEditingController();
    _selectedDate = widget.initialDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _showAddRolePicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final liveRoles = ref.read(allTeamRolesProvider).value ?? TeamRole.values;
    final availableRoles = (liveRoles.where((r) => !_assignments.containsKey(r)).toList())
      ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));

    if (availableRoles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('All available team roles have already been added to the roster.',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 500,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF141C2F) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Role to Add to Roster',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: availableRoles.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final role = availableRoles[index];
                    return ListTile(
                      title: Text(
                        role.displayName,
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppTheme.textLight : AppTheme.textDark,
                        ),
                      ),
                      trailing: const Icon(Icons.add_circle_outline_rounded, color: AppTheme.primaryColor),
                      onTap: () {
                        setState(() {
                          _assignments[role] = [];
                        });
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 3)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryColor,
              surface: Color(0xFF1E293B),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) {
      setState(() => _startTime = picked);
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ?? const TimeOfDay(hour: 11, minute: 30),
    );
    if (picked != null) {
      setState(() => _endTime = picked);
    }
  }

  String _formatTime(TimeOfDay time) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    return DateFormat('h:mm a').format(dt);
  }

  void _openMemberPicker(TeamRole role) {
    final profilesAsync = ref.read(allProfilesProvider);
    final availableProfiles = profilesAsync.value ?? [];

    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 540,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final currentlyAssigned = _assignments[role] ?? [];
            final isDark = Theme.of(context).brightness == Brightness.dark;

            return Container(
              height: adaptiveModalHeight(context, phoneFactor: 0.65, maxDesktopHeight: 580),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF141C2F) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Assign ${role.displayName}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.textLight : AppTheme.textDark,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Select one or more team members to assign to this role.',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.separated(
                      itemCount: availableProfiles.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final member = availableProfiles[index];
                        final isSelected = currentlyAssigned.any((m) => m.id == member.id);

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isSelected
                                  ? AppTheme.primaryColor
                                  : (isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0)),
                            ),
                          ),
                          tileColor: isSelected
                              ? AppTheme.primaryColor.withValues(alpha: 0.1)
                              : Colors.transparent,
                          leading: UserAvatarView(
                            avatarUrl: member.profileImageUrl,
                            name: member.name,
                            radius: 20,
                          ),
                          title: Text(
                            member.name,
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppTheme.textLight : AppTheme.textDark,
                            ),
                          ),
                          subtitle: Text(
                            member.roles.map((r) => r.displayName).join(', '),
                            style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate),
                          ),
                          trailing: Icon(
                            isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                            color: isSelected ? AppTheme.primaryColor : const Color(0xFF94A3B8),
                          ),
                          onTap: () {
                            setModalState(() {
                              setState(() {
                                if (isSelected) {
                                  _assignments[role]!.removeWhere((m) => m.id == member.id);
                                } else {
                                  _assignments[role]!.add(member);
                                }
                              });
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        'Done (${_assignments[role]?.length ?? 0} Selected)',
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveEvent() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedDate == null || _startTime == null || _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Please select Service Date, Start Time, and End Time before publishing.',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final now = DateTime.now();
      final startTimeStr = _formatTime(_startTime!);
      final endTimeStr = _formatTime(_endTime!);

      final worshipLeaderList = _assignments[TeamRole.worshipLeader];
      final primaryWorshipLeader =
          worshipLeaderList != null && worshipLeaderList.isNotEmpty ? worshipLeaderList.first : null;

      final newEvent = Event(
        id: 'event_${now.microsecondsSinceEpoch}',
        title: _titleController.text.trim(),
        dateTime: _selectedDate!,
        startTime: startTimeStr,
        endTime: endTimeStr,
        location: _locationController.text.trim(),
        status: 'Scheduled',
        assignedMembers: _assignments,
        worshipLeader: primaryWorshipLeader,
        fastSongs: const [],
        slowSongs: const [],
        youtubeLinks: const [],
        seenUserIds: const {},
        confirmedUserIds: const {},
      );

      final repo = ref.read(eventRepositoryProvider);
      await repo.createOrUpdateEvent(newEvent, isNewSchedule: true);

      // Focus Calendar on the new event's date and month
      ref.read(selectedCalendarMonthProvider.notifier).state =
          DateTime(newEvent.dateTime.year, newEvent.dateTime.month, 1);
      ref.read(selectedCalendarDateProvider.notifier).state =
          DateTime(newEvent.dateTime.year, newEvent.dateTime.month, newEvent.dateTime.day);

      ref.read(eventsRefreshTriggerProvider.notifier).state++;
      ref.read(notificationsRefreshTriggerProvider.notifier).state++;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Published "${newEvent.title}" to Calendar! 📅',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to publish event: $e'),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = ref.watch(authProvider);
    ref.watch(allProfilesProvider);

    if (currentUser?.canCreateEvents != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Create Service Event')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_person_rounded, size: 64, color: Color(0xFFEF4444)),
                const SizedBox(height: 16),
                Text(
                  'Music Director Access Only',
                  style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Only users with the Music Director role can create church events and assign team rosters.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(color: AppTheme.textSlate),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final formattedDate = _selectedDate != null
        ? DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate!)
        : 'Select Service Date';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Create Service Event',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveEvent,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_rounded, size: 18),
              label: Text(
                'Publish',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final gutter = ResponsiveBreakpoints.gutterForWidth(width);
            final isSplitForm = width >= ResponsiveBreakpoints.splitMedium;

            final eventInfoSection = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Event Information',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Event Title *',
                    hintText: 'e.g. Sunday Morning Service',
                    prefixIcon: const Icon(Icons.event_note_rounded, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Please enter event title' : null,
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF141C2F) : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.calendar_month_rounded,
                              color: AppTheme.primaryColor, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Service Date *',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: AppTheme.textSlate,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                formattedDate,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: _selectedDate != null ? FontWeight.bold : FontWeight.w500,
                                  color: _selectedDate != null
                                      ? (isDark ? AppTheme.textLight : AppTheme.textDark)
                                      : AppTheme.textSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.edit_calendar_rounded, size: 18, color: AppTheme.primaryColor),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _pickStartTime,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF141C2F) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Start Time *',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11, color: AppTheme.textSlate)),
                              const SizedBox(height: 2),
                              Text(
                                _startTime != null ? _formatTime(_startTime!) : 'Select Start Time',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: _startTime != null ? FontWeight.bold : FontWeight.w500,
                                  color: _startTime != null
                                      ? (isDark ? AppTheme.textLight : AppTheme.textDark)
                                      : AppTheme.textSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: _pickEndTime,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF141C2F) : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('End Time *',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11, color: AppTheme.textSlate)),
                              const SizedBox(height: 2),
                              Text(
                                _endTime != null ? _formatTime(_endTime!) : 'Select End Time',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 14,
                                  fontWeight: _endTime != null ? FontWeight.bold : FontWeight.w500,
                                  color: _endTime != null
                                      ? (isDark ? AppTheme.textLight : AppTheme.textDark)
                                      : AppTheme.textSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _locationController,
                  decoration: InputDecoration(
                    labelText: 'Location / Sanctuary *',
                    hintText: 'e.g. Main Sanctuary, Chapel B',
                    prefixIcon: const Icon(Icons.location_on_rounded, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Please enter location' : null,
                ),
              ],
            );

            final rosterSection = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Team Role Assignments',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.textLight : AppTheme.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _showAddRolePicker,
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Add Role'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                        foregroundColor: AppTheme.primaryColor,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        textStyle: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_assignments.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF141C2F) : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0)),
                    ),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(Icons.group_add_rounded, size: 32, color: AppTheme.textSlate),
                          const SizedBox(height: 8),
                          Text(
                            'No roles added to roster yet.',
                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppTheme.textLight : AppTheme.textDark),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap "+ Add Role" to choose which team roles are required for this service.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ..._assignments.keys.map((role) {
                    final assigned = _assignments[role] ?? [];
                    final hasMembers = assigned.isNotEmpty;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF141C2F) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: hasMembers
                              ? const Color(0xFF10B981).withValues(alpha: 0.5)
                              : (isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0)),
                        ),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.only(left: 14, right: 6, top: 4, bottom: 4),
                        title: Text(
                          role.displayName,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSlate,
                          ),
                        ),
                        subtitle: Text(
                          hasMembers ? assigned.map((m) => m.name).join(', ') : 'Unassigned (Tap to assign)',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: hasMembers ? FontWeight.bold : FontWeight.normal,
                            color: hasMembers
                                ? (isDark ? AppTheme.textLight : AppTheme.textDark)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: hasMembers
                                    ? const Color(0xFF10B981).withValues(alpha: 0.15)
                                    : const Color(0xFF64748B).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                hasMembers ? '${assigned.length} Assigned' : '+ Assign',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: hasMembers ? const Color(0xFF10B981) : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline_rounded, color: Color(0xFFEF4444), size: 20),
                              tooltip: 'Remove Role from Roster',
                              onPressed: () {
                                setState(() {
                                  _assignments.remove(role);
                                });
                              },
                            ),
                          ],
                        ),
                        onTap: () => _openMemberPicker(role),
                      ),
                    );
                  }),
              ],
            );

            return SingleChildScrollView(
              padding: EdgeInsets.all(gutter),
              physics: const BouncingScrollPhysics(),
              child: ResponsiveCenter(
                maxWidth: isSplitForm ? 1120 : 760,
                child: isSplitForm
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 5, child: eventInfoSection),
                          const SizedBox(width: 28),
                          Expanded(flex: 5, child: rosterSection),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          eventInfoSection,
                          const SizedBox(height: 28),
                          rosterSection,
                        ],
                      ),
              ),
            );
          },
        ),
      ),
    );
  }
}
