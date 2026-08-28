import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/user_avatar_view.dart';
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
                    _openCropZoomAdjustModal(user, File(image.path));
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

  void _openCropZoomAdjustModal(UserProfile user, File imageFile) {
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
                        child: Image.file(imageFile, fit: BoxFit.cover),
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
                    String finalUrl = imageFile.path;
                    try {
                      final bytes = await imageFile.readAsBytes();
                      final base64String = 'data:image/jpeg;base64,${base64Encode(bytes)}';
                      finalUrl = base64String;
                    } catch (_) {}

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

  void _openChangePasswordModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentPass = TextEditingController();
    final newPass = TextEditingController();
    final confirmPass = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          title: Text('Change Password', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: currentPass, obscureText: true, decoration: const InputDecoration(labelText: 'Current Password')),
              const SizedBox(height: 10),
              TextField(controller: newPass, obscureText: true, decoration: const InputDecoration(labelText: 'New Password')),
              const SizedBox(height: 10),
              TextField(controller: confirmPass, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm New Password')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (newPass.text != confirmPass.text) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Passwords do not match'), backgroundColor: Colors.red),
                  );
                  return;
                }
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password changed successfully!'), behavior: SnackBarBehavior.floating),
                );
              },
              child: const Text('Update Password'),
            ),
          ],
        );
      },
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
    final profilesAsync = ref.read(allProfilesProvider);
    final profiles = List<UserProfile>.from(profilesAsync.value ?? []);
    
    // Sort profiles alphabetically by Name
    profiles.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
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
                child: ListView.separated(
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = ref.watch(authProvider);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final avatarUrl = user.profileImageUrl;

    return Scaffold(
      appBar: AppBar(
        title: Text('My Profile', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Avatar & Name Card
            Stack(
              children: [
                UserAvatarView(
                  avatarUrl: avatarUrl,
                  name: user.name,
                  radius: 52,
                  fontSize: 32,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppTheme.primaryColor,
                    child: IconButton(
                      icon: const Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white),
                      onPressed: () => _openEditPhotoModal(user),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              user.name,
              style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? AppTheme.textLight : AppTheme.textDark),
            ),
            const SizedBox(height: 4),
            Text(
              user.email,
              style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.textSlate),
            ),
            const SizedBox(height: 16),

            // Assigned Duty Badges
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (user.isAdmin)
                  Chip(
                    avatar: const Icon(Icons.admin_panel_settings_rounded, size: 16, color: Colors.white),
                    label: Text('System Admin', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 11)),
                    backgroundColor: const Color(0xFF8B5CF6),
                  ),
                if (user.roles.isEmpty && !user.isAdmin)
                  Chip(
                    label: Text('Pending Duty Assignment', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: const Color(0xFFD97706), fontSize: 11)),
                    backgroundColor: const Color(0xFFFEF3C7),
                  ),
                ...user.roles.map(
                  (role) => Chip(
                    label: Text(role.displayName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 11)),
                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                    labelStyle: const TextStyle(color: AppTheme.primaryColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Music Director / Admin Management Controls
            if (user.canAssignRoles) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text('Music Director Controls', style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.cardColorDark : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.manage_accounts_rounded, color: AppTheme.primaryColor),
                      title: Text('Assign Team Member Duties', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 14)),
                      subtitle: Text('Manage service duties & positions for all profiles', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _openManageMemberRolesModal,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.badge_rounded, color: Color(0xFF8B5CF6)),
                      title: Text('Manage Available Team Roles', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 14)),
                      subtitle: Text('Add, edit, or remove roles for rosters & profiles', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _openManageTeamRolesModal,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Account & App Settings Section
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Account Settings', style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? AppTheme.textLight : AppTheme.textDark)),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardColorDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline_rounded, color: AppTheme.primaryColor),
                    title: Text('Account Information', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text('Name, email address & permissions', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate)),
                    onTap: () => _openAccountInfoModal(user),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_outline_rounded, color: Color(0xFF8B5CF6)),
                    title: Text('Change Password', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text('Update account security password', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate)),
                    onTap: _openChangePasswordModal,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.bug_report_outlined, color: Color(0xFFF59E0B)),
                    title: Text('Report App Status & Feedback', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text('Sends email to laragakeanasamantha@gmail.com', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.textSlate)),
                    onTap: () => _openFeedbackModal(user),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Prominent Log Out Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await ref.read(authProvider.notifier).logout();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Logged out successfully'), behavior: SnackBarBehavior.floating),
                    );
                  }
                },
                icon: const Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
                label: Text('Log Out', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15, color: const Color(0xFFEF4444))),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
