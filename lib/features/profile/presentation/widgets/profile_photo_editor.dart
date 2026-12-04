import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/responsive/adaptive_modal.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/user_avatar_view.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../../service_calendar/data/repositories/event_repository_impl.dart';
import '../../data/datasources/supabase_profile_data_source.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/providers/profile_provider.dart';

/// Result returned from [ProfilePhotoEditor.pickPhotoUrl].
class PhotoSelectionResult {
  final bool changed;
  final String? imageUrl;

  const PhotoSelectionResult({
    required this.changed,
    this.imageUrl,
  });

  const PhotoSelectionResult.cancelled()
      : changed = false,
        imageUrl = null;
}

/// Shared profile photo picker / camera / crop / URL preset / remove sheet
/// used by both [ProfilePage] and [SettingsPage].
class ProfilePhotoEditor {
  ProfilePhotoEditor._();

  static final ImagePicker _picker = ImagePicker();

  static const List<String> _presetAvatars = [
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150',
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150',
    'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=150',
  ];

  /// Opens the photo options sheet and saves any chosen update immediately.
  static Future<void> showEditPhotoModal(
    BuildContext context,
    WidgetRef ref,
    UserProfile user,
  ) async {
    final result = await pickPhotoUrl(
      context,
      currentImageUrl: user.profileImageUrl,
    );
    if (!result.changed) return;

    final updated = result.imageUrl == null || result.imageUrl!.trim().isEmpty
        ? user.copyWith(clearProfileImageUrl: true)
        : user.copyWith(profileImageUrl: result.imageUrl!.trim());

    ref.read(authProvider.notifier).updateActiveProfile(updated);
    await ref.read(supabaseProfileDataSourceProvider).upsertProfile(updated);
    ref.read(profilesRefreshTriggerProvider.notifier).state++;
    ref.read(eventsRefreshTriggerProvider.notifier).state++;

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated.profileImageUrl == null
                ? 'Profile photo removed'
                : 'Updated profile photo!',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Opens the photo source chooser (Gallery, Camera, Preset/URL, Remove) and
  /// returns the chosen photo URL (or `null` when removed) so callers like the
  /// Edit Profile sheet can show a live preview before saving.
  static Future<PhotoSelectionResult> pickPhotoUrl(
    BuildContext context, {
    String? currentImageUrl,
  }) async {
    final hasCurrentPhoto =
        currentImageUrl != null && currentImageUrl.trim().isNotEmpty;

    final action = await showAdaptiveModalSheet<String>(
      context: context,
      maxDialogWidth: 440,
      builder: (modalContext) {
        final isDark = AppTheme.isDarkMode(modalContext);
        final accent = AppTheme.accentColor(modalContext);

        return Material(
          color: AppTheme.surfaceColor(modalContext),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            side: isDark
                ? const BorderSide(color: AppTheme.borderDark)
                : BorderSide.none,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor(modalContext),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Text(
                    'Update Profile Photo',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryTextColor(modalContext),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _PhotoOptionTile(
                    icon: Icons.photo_library_rounded,
                    iconColor: accent,
                    title: 'Choose from Gallery',
                    subtitle: 'Pick a photo from your device & adjust crop',
                    onTap: () => Navigator.of(modalContext).pop('gallery'),
                  ),
                  const Divider(height: 1),
                  _PhotoOptionTile(
                    icon: Icons.camera_alt_rounded,
                    iconColor: AppTheme.successColor(modalContext),
                    title: 'Take Photo',
                    subtitle: 'Capture a new picture with your camera',
                    onTap: () => Navigator.of(modalContext).pop('camera'),
                  ),
                  const Divider(height: 1),
                  _PhotoOptionTile(
                    icon: Icons.link_rounded,
                    iconColor: isDark
                        ? const Color(0xFFA78BFA)
                        : const Color(0xFF7C3AED),
                    title: 'Preset Avatar or Image URL',
                    subtitle: 'Pick a preset avatar or paste an image link',
                    onTap: () => Navigator.of(modalContext).pop('url'),
                  ),
                  if (hasCurrentPhoto) ...[
                    const Divider(height: 1),
                    _PhotoOptionTile(
                      icon: Icons.delete_outline_rounded,
                      iconColor: AppTheme.dangerColor(modalContext),
                      title: 'Remove Photo',
                      subtitle: 'Reset back to your initials avatar',
                      isDestructive: true,
                      onTap: () => Navigator.of(modalContext).pop('remove'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );

    if (action == null || !context.mounted) {
      return const PhotoSelectionResult.cancelled();
    }

    switch (action) {
      case 'gallery':
        return _pickFromImageSource(context, ImageSource.gallery);
      case 'camera':
        return _pickFromImageSource(context, ImageSource.camera);
      case 'url':
        return _openPresetUrlModal(context, currentImageUrl: currentImageUrl);
      case 'remove':
        return const PhotoSelectionResult(changed: true, imageUrl: null);
      default:
        return const PhotoSelectionResult.cancelled();
    }
  }

  static Future<PhotoSelectionResult> _pickFromImageSource(
    BuildContext context,
    ImageSource source,
  ) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 75,
        preferredCameraDevice: CameraDevice.front,
      );
      if (image == null || !context.mounted) {
        return const PhotoSelectionResult.cancelled();
      }
      final bytes = await image.readAsBytes();
      if (!context.mounted) return const PhotoSelectionResult.cancelled();
      return _openCropZoomAdjustModal(context, bytes);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              source == ImageSource.camera && kIsWeb
                  ? 'Camera capture is unavailable in this browser. Try choosing from Gallery.'
                  : 'Could not access ${source == ImageSource.camera ? 'camera' : 'gallery'}. Please check permissions.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return const PhotoSelectionResult.cancelled();
    }
  }

  static Future<PhotoSelectionResult> _openCropZoomAdjustModal(
    BuildContext context,
    Uint8List imageBytes,
  ) async {
    final transformController = TransformationController();
    double zoomScale = 1.0;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            final accent = AppTheme.accentColor(context);
            return AlertDialog(
              title: Text(
                'Adjust Photo (Crop & Zoom)',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppTheme.primaryTextColor(context),
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Pinch or drag to position your profile avatar:',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppTheme.secondaryTextColor(context),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: accent, width: 3),
                      boxShadow: AppTheme.adaptiveCardShadow(context),
                    ),
                    child: ClipOval(
                      child: InteractiveViewer(
                        transformationController: transformController,
                        minScale: 1.0,
                        maxScale: 3.5,
                        onInteractionUpdate: (_) {
                          setStateModal(() {
                            zoomScale =
                                transformController.value.getMaxScaleOnAxis();
                          });
                        },
                        child: Image.memory(imageBytes, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        Icons.zoom_out,
                        size: 18,
                        color: AppTheme.secondaryTextColor(context),
                      ),
                      Expanded(
                        child: Slider(
                          value: zoomScale.clamp(1.0, 3.5),
                          min: 1.0,
                          max: 3.5,
                          activeColor: accent,
                          onChanged: (val) {
                            setStateModal(() {
                              zoomScale = val;
                              transformController.value =
                                  Matrix4.diagonal3Values(val, val, 1.0);
                            });
                          },
                        ),
                      ),
                      Icon(Icons.zoom_in, size: 18, color: accent),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Use Photo'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true) {
      return const PhotoSelectionResult.cancelled();
    }

    final finalUrl = 'data:image/jpeg;base64,${base64Encode(imageBytes)}';
    return PhotoSelectionResult(changed: true, imageUrl: finalUrl);
  }

  static Future<PhotoSelectionResult> _openPresetUrlModal(
    BuildContext context, {
    String? currentImageUrl,
  }) async {
    final initialUrl = (currentImageUrl != null &&
            !currentImageUrl.startsWith('data:image/'))
        ? currentImageUrl
        : '';
    final controller = TextEditingController(text: initialUrl);

    final selectedUrl = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final previewUrl = controller.text.trim();
            final accent = AppTheme.accentColor(context);

            return AlertDialog(
              title: Text(
                'Preset Avatar or Image URL',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: AppTheme.primaryTextColor(context),
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    UserAvatarView(
                      avatarUrl: previewUrl.isEmpty ? currentImageUrl : previewUrl,
                      name: 'Preview',
                      radius: 36,
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: controller,
                      onChanged: (_) => setModalState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'https://images.unsplash.com/...',
                        labelText: 'Profile Image URL',
                        prefixIcon: Icon(Icons.link_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Or tap a preset avatar:',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.secondaryTextColor(context),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _presetAvatars.map((url) {
                        final isSelected = previewUrl == url;
                        return GestureDetector(
                          onTap: () => setModalState(() => controller.text = url),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? accent : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 22,
                              backgroundImage: NetworkImage(url),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final trimmed = controller.text.trim();
                    if (trimmed.isEmpty) return;
                    Navigator.of(dialogContext).pop(trimmed);
                  },
                  child: const Text('Use Photo'),
                ),
              ],
            );
          },
        );
      },
    );

    if (selectedUrl == null) {
      return const PhotoSelectionResult.cancelled();
    }
    return PhotoSelectionResult(changed: true, imageUrl: selectedUrl);
  }
}

class _PhotoOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool isDestructive;
  final VoidCallback onTap;

  const _PhotoOptionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.isDestructive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minVerticalPadding: 12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: isDestructive
              ? AppTheme.dangerColor(context)
              : AppTheme.primaryTextColor(context),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          color: AppTheme.secondaryTextColor(context),
        ),
      ),
      onTap: onTap,
    );
  }
}
