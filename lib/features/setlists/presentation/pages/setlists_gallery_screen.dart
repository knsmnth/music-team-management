import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/responsive/responsive_breakpoints.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/pending_role_access_gate.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../data/repositories/setlist_repository_impl.dart';
import '../../domain/entities/setlist.dart';

class SetlistsGalleryScreen extends ConsumerWidget {
  const SetlistsGalleryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(authProvider);
    final setlistsAsync = ref.watch(allSetlistsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'All Setlists Gallery',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
      ),
      body: (currentUser != null && !currentUser.hasAssignedRole)
          ? const PendingRoleAccessGate(featureTitle: 'Worship Setlists')
          : setlistsAsync.when(
        data: (setlists) {
          if (setlists.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.queue_music_rounded, size: 64, color: Color(0xFF94A3B8)),
                  const SizedBox(height: 16),
                  Text(
                    'No Setlists Created Yet',
                    style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create your first setlist from the dashboard or calendar.',
                    style: GoogleFonts.plusJakartaSans(color: AppTheme.textSlate),
                  ),
                ],
              ),
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final gutter = ResponsiveBreakpoints.gutterForWidth(width);
              final columns = ResponsiveBreakpoints.columnsForWidth(
                width,
                twoColMinWidth: 640,
                threeColMinWidth: 1080,
                maxColumns: 3,
              );

              if (columns == 1) {
                return ListView.separated(
                  padding: EdgeInsets.all(gutter),
                  physics: const BouncingScrollPhysics(),
                  itemCount: setlists.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    return _GallerySetlistCard(setlist: setlists[index]);
                  },
                );
              }

              return ResponsiveCenter(
                maxWidth: ResponsiveBreakpoints.maxCanvasWidth,
                child: GridView.builder(
                  padding: EdgeInsets.all(gutter),
                  physics: const BouncingScrollPhysics(),
                  itemCount: setlists.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisExtent: 196,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemBuilder: (context, index) {
                    return _GallerySetlistCard(setlist: setlists[index]);
                  },
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading setlists: $err')),
      ),
    );
  }
}

class _GallerySetlistCard extends ConsumerWidget {
  final Setlist setlist;

  const _GallerySetlistCard({required this.setlist});

  bool _canDeleteSetlist(Setlist setlist, UserProfile? currentUser) {
    if (currentUser == null) return false;
    if (currentUser.isMusicDirector == true || currentUser.isAdmin == true) {
      return true;
    }
    if (setlist.createdBy.isNotEmpty &&
        (setlist.createdBy == currentUser.id ||
            setlist.createdBy == currentUser.name ||
            setlist.createdBy == currentUser.email)) {
      return true;
    }
    return false;
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF141C2F) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.delete_forever_rounded, color: Color(0xFFEF4444), size: 26),
              const SizedBox(width: 8),
              Text(
                'Delete Setlist',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to delete "${setlist.title}"? This action cannot be undone.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'Cancel',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: AppTheme.textSlate),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                'Delete',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        await ref.read(setlistRepositoryProvider).deleteSetlist(setlist.id);
        ref.read(setlistsRefreshTriggerProvider.notifier).state++;
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Setlist deleted successfully.'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Color(0xFF10B981),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete setlist: $e'),
              backgroundColor: const Color(0xFFEF4444),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(authProvider);
    final canDelete = _canDeleteSetlist(setlist, currentUser);

    final isReady = setlist.status.toLowerCase() == 'ready';
    final dateStr = setlist.eventDate != null
        ? DateFormat('MMMM d, yyyy').format(setlist.eventDate!)
        : 'Service Setlist';

    final bgImage = setlist.coverImageUrl ??
        'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=600';

    return InkWell(
      onTap: () {
        context.push('/setlists/${setlist.id}');
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.cardShadow,
          image: DecorationImage(
            image: NetworkImage(bgImage),
            fit: BoxFit.cover,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              // Gradient Overlay
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Color.fromRGBO(0, 0, 0, 0.88),
                        Color.fromRGBO(0, 0, 0, 0.3),
                        Colors.transparent,
                      ],
                      stops: [0.0, 0.6, 1.0],
                    ),
                  ),
                ),
              ),
              // Top Actions (Status Pill & Delete Button)
              Positioned(
                top: 10,
                right: 10,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (canDelete)
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.85),
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 18),
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          padding: const EdgeInsets.all(6),
                          tooltip: 'Delete Setlist',
                          onPressed: () => _confirmDelete(context, ref),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isReady
                            ? const Color(0xFF22C55E).withValues(alpha: 0.3)
                            : const Color(0xFF3B82F6).withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isReady ? const Color(0xFF22C55E) : const Color(0xFF3B82F6),
                        ),
                      ),
                      child: Text(
                        setlist.status,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isReady ? const Color(0xFF4ADE80) : const Color(0xFF60A5FA),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Content Bottom Info
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      setlist.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$dateStr • ${setlist.songCount} Songs • ${setlist.categories.length} Categories',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFCBD5E1),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
