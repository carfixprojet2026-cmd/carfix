import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class SafeAvatar extends StatelessWidget {
  final double size;
  final String initials;
  final String? imageUrl;
  final VoidCallback? onTap;
  final bool showBadge;

  const SafeAvatar({
    super.key,
    this.size = 36,
    this.initials = 'AV',
    this.imageUrl,
    this.onTap,
    this.showBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    Widget avatarContent = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryOrange.withValues(alpha: 0.25),
            AppColors.surfaceContainerHigh,
          ],
        ),
        border: Border.all(
          color: AppColors.primaryOrange.withValues(alpha: 0.6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryOrange.withValues(alpha: 0.25),
            blurRadius: 8,
          ),
        ],
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.38,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );

    if (imageUrl != null &&
        imageUrl!.isNotEmpty &&
        !imageUrl!.contains('lh3.googleusercontent.com')) {
      avatarContent = ClipOval(
        child: Image.network(
          imageUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => avatarContent,
        ),
      );
    }

    if (onTap != null) {
      avatarContent = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(size),
        child: avatarContent,
      );
    }

    return avatarContent;
  }
}
