import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/providers/assignment_state_provider.dart';

class EventDetailPage extends ConsumerWidget {
  final String eventId;

  const EventDetailPage({
    super.key,
    required this.eventId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(calendarAssignmentsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Event Details',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
          ),
        ),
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
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 16, color: AppTheme.textSlate),
                  const SizedBox(width: 8),
                  Text(
                    'August 2, 2026 at 9:00 AM',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      color: AppTheme.textSlate,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 16, color: AppTheme.textSlate),
                  const SizedBox(width: 8),
                  Text(
                    'Main Sanctuary',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      color: AppTheme.textSlate,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    context.go('/calendar/$eventId/setlist');
                  },
                  icon: const Icon(Icons.playlist_add_rounded),
                  label: const Text('Open Setlist Builder (Fast & Slow Songs)'),
                ),
              ),
              const Divider(height: 32),
              Text(
                'Team Roles & Read Receipts',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 16),

              // Dynamic Assignments List
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: assignments.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final assignment = assignments[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.cardColorDark : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: assignment.isConfirmed
                            ? const Color(0xFF22C55E).withValues(alpha: 0.4)
                            : assignment.isUnassigned
                                ? (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9))
                                : const Color(0xFF135BEC).withValues(alpha: 0.4),
                      ),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                assignment.role,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  color: AppTheme.textSlate,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                assignment.name,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: assignment.isUnassigned
                                      ? AppTheme.textSlate
                                      : (isDark ? AppTheme.textLight : AppTheme.textDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: (assignment.isUnassigned || assignment.isConfirmed)
                              ? null
                              : () {
                                  ref
                                      .read(calendarAssignmentsProvider.notifier)
                                      .confirmAssignment(assignment.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          'Confirmed assignment for ${assignment.role}!'),
                                    ),
                                  );
                                },
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: assignment.isConfirmed
                                  ? const Color(0xFFDCFCE7)
                                  : assignment.isUnassigned
                                      ? const Color(0xFFF1F5F9)
                                      : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (assignment.isConfirmed) ...[
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 14,
                                    color: Color(0xFF15803D),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  assignment.isConfirmed
                                      ? 'Confirmed'
                                      : assignment.isUnassigned
                                          ? 'Unassigned'
                                          : 'Tap to Confirm',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: assignment.isConfirmed
                                        ? const Color(0xFF15803D)
                                        : assignment.isUnassigned
                                            ? AppTheme.textSlate
                                            : const Color(0xFF1D4ED8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
