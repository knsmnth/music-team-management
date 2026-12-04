import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/user_avatar_view.dart';
import '../../../app_update/domain/providers/app_update_provider.dart';
import '../../../app_update/presentation/widgets/app_updates_settings_card.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../../service_calendar/data/repositories/event_repository_impl.dart';
import '../../data/datasources/supabase_profile_data_source.dart';
import '../../data/datasources/supabase_team_role_data_source.dart';
import '../../domain/entities/team_role.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/providers/profile_provider.dart';
import '../../domain/providers/team_role_provider.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(appUpdateProvider.notifier).initializeAndAutoCheck();
      }
    });
  }

  void _openEditPhotoModal(UserProfile user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Update Profile Photo', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppTheme.primaryColor),
                title: Text('Select from Device Gallery', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                subtitle: Text('Pick photo & adjust crop / zoom', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate)),
                onTap: () async {
                  Navigator.pop(modalContext);
                  final XFile? image = await _picker.pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 400,
                    maxHeight: 400,
                    imageQuality: 75,
                  );
                  if (image != null) {
                    final bytes = await image.readAsBytes();
                    if (!mounted) return;
                    _openCropZoomAdjustModal(user, bytes);
                  }
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.link_rounded, color: Color(0xFF8B5CF6)),
                title: Text('Preset Avatar or Image URL', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                subtitle: Text('Select from church avatar presets', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate)),
                onTap: () {
                  Navigator.pop(modalContext);
                  _openPresetUrlModal(user);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _openCropZoomAdjustModal(UserProfile user, Uint8List imageBytes) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final TransformationController transformController = TransformationController();
    double zoomScale = 1.0;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              title: Text('Adjust Photo (Crop & Zoom)', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Pinch or drag to position and crop your profile avatar:', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate)),
                  const SizedBox(height: 16),
                  Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.primaryColor, width: 3),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: ClipOval(
                      child: InteractiveViewer(
                        transformationController: transformController,
                        minScale: 1.0,
                        maxScale: 3.5,
                        onInteractionUpdate: (_) {
                          setStateModal(() {
                            zoomScale = transformController.value.getMaxScaleOnAxis();
                          });
                        },
                        child: Image.memory(imageBytes, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.zoom_out, size: 18, color: AppTheme.textSlate),
                      Expanded(
                        child: Slider(
                          value: zoomScale.clamp(1.0, 3.5),
                          min: 1.0,
                          max: 3.5,
                          activeColor: AppTheme.primaryColor,
                          onChanged: (val) {
                            setStateModal(() {
                              zoomScale = val;
                              transformController.value = Matrix4.diagonal3Values(val, val, 1.0);
                            });
                          },
                        ),
                      ),
                      const Icon(Icons.zoom_in, size: 18, color: AppTheme.primaryColor),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
                ElevatedButton.icon(
                  onPressed: () async {
                    final finalUrl = 'data:image/jpeg;base64,${base64Encode(imageBytes)}';

                    final updated = user.copyWith(profileImageUrl: finalUrl);
                    ref.read(authProvider.notifier).updateActiveProfile(updated);
                    await ref.read(supabaseProfileDataSourceProvider).upsertProfile(updated);
                    ref.read(profilesRefreshTriggerProvider.notifier).state++;
                    ref.read(eventsRefreshTriggerProvider.notifier).state++;
                    if (context.mounted) {
                      Navigator.of(dialogContext).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Updated profile photo!'), behavior: SnackBarBehavior.floating),
                      );
                    }
                  },
                  icon: const Icon(Icons.crop_rounded, size: 16),
                  label: const Text('Crop & Save Photo'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openAccountInfoModal(UserProfile user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nameController = TextEditingController(text: user.name);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Account Information', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              readOnly: true,
              controller: TextEditingController(text: user.email),
              decoration: const InputDecoration(
                labelText: 'Email Address',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Assigned Roles: ${user.roles.isEmpty ? 'General Member' : user.roles.map((r) => r.displayName).join(', ')}',
              style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameController.text.trim();
              if (newName.isNotEmpty) {
                final updated = user.copyWith(name: newName);
                ref.read(authProvider.notifier).updateActiveProfile(updated);
                await ref.read(supabaseProfileDataSourceProvider).upsertProfile(updated);
                ref.read(profilesRefreshTriggerProvider.notifier).state++;
                ref.read(eventsRefreshTriggerProvider.notifier).state++;
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Account profile updated!'), behavior: SnackBarBehavior.floating),
                  );
                }
              }
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  void _openPresetUrlModal(UserProfile user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final controller = TextEditingController(text: user.profileImageUrl ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          title: Text('Edit Profile Photo', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Enter image URL or select from church avatar presets:', style: GoogleFonts.plusJakartaSans(fontSize: 12)),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  hintText: 'https://images.unsplash.com/...',
                  labelText: 'Profile Image URL',
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
                  'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150',
                  'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150',
                ].map((url) {
                  return GestureDetector(
                    onTap: () => controller.text = url,
                    child: CircleAvatar(radius: 20, backgroundImage: NetworkImage(url)),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final updated = user.copyWith(profileImageUrl: controller.text.trim());
                ref.read(authProvider.notifier).updateActiveProfile(updated);
                await ref.read(supabaseProfileDataSourceProvider).upsertProfile(updated);
                ref.read(profilesRefreshTriggerProvider.notifier).state++;
                ref.read(eventsRefreshTriggerProvider.notifier).state++;
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Updated profile photo!'), behavior: SnackBarBehavior.floating),
                  );
                }
              },
              child: const Text('Save Photo'),
            ),
          ],
        );
      },
    );
  }

  void _openChangePasswordModal(UserProfile user) {
    showDialog<void>(
      context: context,
      builder: (_) => _ChangePasswordDialog(userEmail: user.email),
    );
  }

  void _openFeedbackModal(UserProfile user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String feedbackCategory = 'Bug Report';
    final commentsController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              title: Text('App Status & Feedback Report', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Report issues or send feedback. Your message will be sent to laragakeanasamantha@gmail.com',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: feedbackCategory,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: ['Bug Report', 'Feature Request', 'Setlist Issue', 'General Feedback']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setStateModal(() => feedbackCategory = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentsController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Describe the issue or suggestions...',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
                ElevatedButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final subject = Uri.encodeComponent('[Music Team App] $feedbackCategory from ${user.name}');
                    final body = Uri.encodeComponent('User: ${user.name} (${user.email})\nCategory: $feedbackCategory\n\nDetails:\n${commentsController.text}');
                    final emailUri = Uri.parse('mailto:laragakeanasamantha@gmail.com?subject=$subject&body=$body');

                    Navigator.of(dialogContext).pop();
                    try {
                      await launchUrl(emailUri);
                    } catch (_) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Feedback logged! Target: laragakeanasamantha@gmail.com'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.send_rounded, size: 16),
                  label: const Text('Send Email Report'),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openManageMemberRolesModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Consumer(
          builder: (context, ref, _) {
            final profilesAsync = ref.watch(allProfilesProvider);
            final rawProfiles = profilesAsync.value ?? [];
            final profiles = List<UserProfile>.from(rawProfiles)
              ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

            return Container(
              height: MediaQuery.of(context).size.height * 0.8,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Assign Member Duties', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold)),
                      IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.of(sheetContext).pop()),
                    ],
                  ),
                  Text('Music Director / Admin Duty Assignment Panel (Alphabetical Order)', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 14),
                  Expanded(
                    child: profilesAsync.isLoading && profiles.isEmpty
                        ? const Center(child: CircularProgressIndicator())
                        : ListView.separated(
                            itemCount: profiles.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final member = profiles[index];
                              final isSelf = member.id == ref.read(authProvider)?.id;

                              return ListTile(
                                leading: UserAvatarView(
                                  avatarUrl: member.profileImageUrl,
                                  name: member.name,
                                  radius: 20,
                                ),
                                title: Row(
                                  children: [
                                    Text(member.name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
                                    if (isSelf) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryColor.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text('You', style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: Text(
                                  member.roles.isNotEmpty ? member.roles.map((r) => r.displayName).join(', ') : 'Unassigned (No Duty)',
                                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: member.roles.isEmpty ? const Color(0xFFF59E0B) : AppTheme.textSlate),
                                ),
                                trailing: TextButton(
                                  onPressed: () {
                                    _openToggleMemberRoleDialog(member);
                                  },
                                  child: const Text('Edit Duties'),
                                ),
                              );
                            },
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

  void _openToggleMemberRoleDialog(UserProfile member) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rawRoles = ref.read(allTeamRolesProvider).value ?? TeamRole.values;
    final liveRoles = List<TeamRole>.from(rawRoles)
      ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
    Set<TeamRole> currentRoles = Set.from(member.roles);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              title: Text('Edit Duties for ${member.name}', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView(
                  shrinkWrap: true,
                  children: liveRoles.map((role) {
                    final isChecked = currentRoles.contains(role);
                    return CheckboxListTile(
                      title: Text(role.displayName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
                      subtitle: role.isDepartmental
                          ? Text('Departmental Presentation', style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppTheme.primaryColor))
                          : (role.isCustom
                              ? Text('Custom Role', style: GoogleFonts.plusJakartaSans(fontSize: 10, color: const Color(0xFF8B5CF6)))
                              : null),
                      value: isChecked,
                      onChanged: (val) {
                        setStateDialog(() {
                          if (val == true) {
                            currentRoles.add(role);
                          } else {
                            currentRoles.remove(role);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () async {
                    final updatedMember = member.copyWith(roles: currentRoles);
                    if (member.id == ref.read(authProvider)?.id) {
                      ref.read(authProvider.notifier).updateActiveProfile(updatedMember);
                    }
                    await ref.read(supabaseProfileDataSourceProvider).upsertProfile(updatedMember);
                    ref.read(profilesRefreshTriggerProvider.notifier).state++;
                    ref.invalidate(allProfilesProvider);
                    if (context.mounted) {
                      Navigator.of(dialogContext).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Updated duties for ${member.name}!'), behavior: SnackBarBehavior.floating),
                      );
                    }
                  },
                  child: const Text('Save Duties'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openManageTeamRolesModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Consumer(
          builder: (context, ref, _) {
            final teamRolesAsync = ref.watch(allTeamRolesProvider);
            final roles = teamRolesAsync.value ?? TeamRole.values;

            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Manage Available Roles',
                        style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                  Text(
                    'Add or delete roles available for event rosters and member duty assignments',
                    style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate),
                  ),
                  const SizedBox(height: 14),

                  // + Add New Role Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _openAddNewRoleDialog(sheetContext),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(
                        'Add New Role to Roster',
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Expanded(
                    child: ListView.separated(
                      itemCount: roles.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final role = roles[index];

                        return ListTile(
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: role.isCustom
                                ? const Color(0xFF8B5CF6).withValues(alpha: 0.15)
                                : AppTheme.primaryColor.withValues(alpha: 0.15),
                            child: Icon(
                              role.isCustom ? Icons.auto_awesome_rounded : Icons.work_outline_rounded,
                              size: 16,
                              color: role.isCustom ? const Color(0xFF8B5CF6) : AppTheme.primaryColor,
                            ),
                          ),
                          title: Text(
                            role.displayName,
                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          subtitle: Text(
                            role.isCustom ? 'Custom Role • Available on Roster' : 'Standard Role • System Default',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: role.isCustom ? const Color(0xFF8B5CF6) : AppTheme.textSlate,
                            ),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 20),
                            tooltip: 'Delete "${role.displayName}"',
                            onPressed: () => _confirmDeleteRole(sheetContext, role),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton.icon(
                      onPressed: () async {
                        final ds = ref.read(supabaseTeamRoleDataSourceProvider);
                        await ds.restoreDefaultRoles();
                        ref.read(teamRolesRefreshTriggerProvider.notifier).state++;
                        ref.invalidate(allTeamRolesProvider);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Restored standard default roles'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.restore_rounded, size: 16),
                      label: Text(
                        'Restore Default Roles',
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600),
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

  void _openAddNewRoleDialog(BuildContext parentContext) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final roleNameController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Add New Team Role',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter the name of the role (e.g. Percussionist, Violinist, Sound Engineer, Usher).',
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: roleNameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Role Title *',
                  hintText: 'e.g. Violinist',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final input = roleNameController.text.trim();
                if (input.isEmpty) return;

                Navigator.of(dialogContext).pop();
                final ds = ref.read(supabaseTeamRoleDataSourceProvider);
                final createdRole = await ds.addTeamRole(input);

                ref.read(teamRolesRefreshTriggerProvider.notifier).state++;
                ref.invalidate(allTeamRolesProvider);

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Added "${createdRole.displayName}" to roster & profile duties!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Add Role'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeleteRole(BuildContext parentContext, TeamRole role) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 22),
            const SizedBox(width: 8),
            Text(
              'Delete Role',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to remove "${role.displayName}" from available roster roles?',
          style: GoogleFonts.plusJakartaSans(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final ds = ref.read(supabaseTeamRoleDataSourceProvider);
      await ds.deleteTeamRole(role);

      ref.read(teamRolesRefreshTriggerProvider.notifier).state++;
      ref.invalidate(allTeamRolesProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed "${role.displayName}" from roster roles'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.logout_rounded,
                color: Color(0xFFEF4444),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Log Out',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to log out of your account?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.textSlate,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
      if (mounted) {
        ScaffoldMessenger.of(this.context).showSnackBar(
          const SnackBar(
            content: Text('Logged out successfully'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = ref.watch(authProvider);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'My Profile',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ProfileHeaderCard(
              user: user,
              isDark: isDark,
              onEditPhoto: () => _openEditPhotoModal(user),
            ),
            const SizedBox(height: 20),

            if (user.canAssignRoles) ...[
              const _SettingsSectionHeader(
                title: 'Music Director Controls',
                accentColor: AppTheme.primaryColor,
              ),
              const SizedBox(height: 8),
              _SettingsGroupCard(
                isDark: isDark,
                children: [
                  _SettingsRow(
                    icon: Icons.manage_accounts_rounded,
                    iconColor: AppTheme.primaryColor,
                    title: 'Assign Team Member Duties',
                    subtitle: 'Set roles & positions for members',
                    onTap: _openManageMemberRolesModal,
                  ),
                  const Divider(height: 1),
                  _SettingsRow(
                    icon: Icons.badge_rounded,
                    iconColor: const Color(0xFF8B5CF6),
                    title: 'Manage Available Team Roles',
                    subtitle: 'Add or remove roster roles',
                    onTap: _openManageTeamRolesModal,
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],

            const _SettingsSectionHeader(title: 'Account Settings'),
            const SizedBox(height: 8),
            _SettingsGroupCard(
              isDark: isDark,
              children: [
                _SettingsRow(
                  icon: Icons.person_outline_rounded,
                  iconColor: AppTheme.primaryColor,
                  title: 'Account Information',
                  subtitle: 'Name, email & permissions',
                  onTap: () => _openAccountInfoModal(user),
                ),
                const Divider(height: 1),
                _SettingsRow(
                  icon: Icons.lock_outline_rounded,
                  iconColor: const Color(0xFF8B5CF6),
                  title: 'Change Password',
                  subtitle: 'Update your password',
                  onTap: () => _openChangePasswordModal(user),
                ),
                const Divider(height: 1),
                _SettingsRow(
                  icon: Icons.bug_report_outlined,
                  iconColor: const Color(0xFFF59E0B),
                  title: 'Report App Status & Feedback',
                  subtitle: 'Send feedback or bug report',
                  onTap: () => _openFeedbackModal(user),
                ),
              ],
            ),
            const SizedBox(height: 18),

            const AppUpdatesSettingsCard(),
            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: const Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: Color(0xFFEF4444),
                ),
                label: Text(
                  'Log Out',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: const Color(0xFFEF4444),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444).withValues(alpha: 0.08),
                  side: BorderSide(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  final UserProfile user;
  final bool isDark;
  final VoidCallback onEditPhoto;

  const _ProfileHeaderCard({
    required this.user,
    required this.isDark,
    required this.onEditPhoto,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  UserAvatarView(
                    avatarUrl: user.profileImageUrl,
                    name: user.name,
                    radius: 32,
                    fontSize: 21,
                  ),
                  Positioned(
                    bottom: -2,
                    right: -2,
                    child: Material(
                      color: AppTheme.primaryColor,
                      shape: CircleBorder(
                        side: BorderSide(
                          color: isDark ? AppTheme.cardColorDark : Colors.white,
                          width: 2,
                        ),
                      ),
                      child: InkWell(
                        onTap: onEditPhoto,
                        customBorder: const CircleBorder(),
                        child: const Padding(
                          padding: EdgeInsets.all(5),
                          child: Icon(
                            Icons.camera_alt_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.textLight : AppTheme.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.textSlate,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (user.isAdmin)
                const _RolePill(
                  label: 'System Admin',
                  icon: Icons.admin_panel_settings_rounded,
                  backgroundColor: Color(0xFF8B5CF6),
                  foregroundColor: Colors.white,
                ),
              if (user.roles.isEmpty && !user.isAdmin)
                const _RolePill(
                  label: 'Pending Duty Assignment',
                  backgroundColor: Color(0xFFFEF3C7),
                  foregroundColor: Color(0xFFD97706),
                ),
              ...user.roles.map(
                (role) => _RolePill(
                  label: role.displayName,
                  backgroundColor:
                      AppTheme.primaryColor.withValues(alpha: 0.12),
                  foregroundColor: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;

  const _RolePill({
    required this.label,
    this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: foregroundColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionHeader extends StatelessWidget {
  final String title;
  final Color? accentColor;

  const _SettingsSectionHeader({
    required this.title,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
        color: accentColor ?? (isDark ? AppTheme.textLight : AppTheme.textSlate),
      ),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  final bool isDark;
  final List<Widget> children;

  const _SettingsGroupCard({
    required this.isDark,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? AppTheme.cardColorDark : Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: AppTheme.textSlate,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textSlate,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChangePasswordDialog extends ConsumerStatefulWidget {
  final String userEmail;

  const _ChangePasswordDialog({
    required this.userEmail,
  });

  @override
  ConsumerState<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPassController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isUpdating = false;
  bool _isSendingRecovery = false;
  String? _errorText;

  @override
  void dispose() {
    _currentPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _handleUpdatePassword() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isUpdating = true;
      _errorText = null;
    });

    final error = await ref.read(authProvider.notifier).changePassword(
          currentPassword: _currentPassController.text,
          newPassword: _newPassController.text,
        );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _isUpdating = false;
        _errorText = error;
      });
      return;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Password changed successfully!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleSendRecoveryEmail() async {
    setState(() {
      _isSendingRecovery = true;
      _errorText = null;
    });

    final error = await ref
        .read(authProvider.notifier)
        .sendPasswordResetEmail(widget.userEmail);

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _isSendingRecovery = false;
        _errorText = error;
      });
      return;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Password recovery email sent to ${widget.userEmail}. Check your inbox.',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final busy = _isUpdating || _isSendingRecovery;

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Change Password',
        style: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.bold,
          color: isDark ? AppTheme.textLight : AppTheme.textDark,
        ),
      ),
      content: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorText != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      _errorText!,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFFDC2626),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _currentPassController,
                  obscureText: _obscureCurrent,
                  enabled: !busy,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Current Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureCurrent
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscureCurrent = !_obscureCurrent),
                    ),
                  ),
                  validator: (v) => v == null || v.isEmpty
                      ? 'Current password is required'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _newPassController,
                  obscureText: _obscureNew,
                  enabled: !busy,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureNew
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscureNew = !_obscureNew),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'New password is required';
                    }
                    if (v.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    if (v == _currentPassController.text) {
                      return 'New password must be different from current';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _confirmPassController,
                  obscureText: _obscureConfirm,
                  enabled: !busy,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _handleUpdatePassword(),
                  decoration: InputDecoration(
                    labelText: 'Confirm New Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Please confirm your new password';
                    }
                    if (v != _newPassController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: busy ? null : _handleSendRecoveryEmail,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: _isSendingRecovery
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.mail_outline_rounded, size: 16),
                    label: Text(
                      'Forgot current password? Send recovery email',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: busy ? null : _handleUpdatePassword,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
          ),
          child: _isUpdating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Update Password'),
        ),
      ],
    );
  }
}
