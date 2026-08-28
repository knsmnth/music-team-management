import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../utils/avatar_image_helper.dart';

class UserAvatarView extends StatelessWidget {
  final String? avatarUrl;
  final String name;
  final double radius;
  final Color? backgroundColor;
  final Color? textColor;
  final double? fontSize;

  const UserAvatarView({
    super.key,
    required this.avatarUrl,
    required this.name,
    this.radius = 20,
    this.backgroundColor,
    this.textColor,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final imageProvider = getAvatarImageProvider(avatarUrl);
    final initial = name.trim().isNotEmpty ? name.trim().substring(0, 1).toUpperCase() : 'U';

    final bg = backgroundColor ?? AppTheme.primaryColor.withValues(alpha: 0.15);
    final fg = textColor ?? AppTheme.primaryColor;
    final size = fontSize ?? (radius * 0.85);

    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      backgroundImage: imageProvider,
      child: imageProvider == null
          ? Text(
              initial,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: size,
                color: fg,
              ),
            )
          : null,
    );
  }
}
