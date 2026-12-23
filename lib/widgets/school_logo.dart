import 'package:flutter/material.dart';

import '../config/school_config.dart';
import '../theme/app_theme.dart';

/// Displays the official Chadalawada EM School crest logo with a clean
/// vector fallback in case the image asset cannot be decoded.
class SchoolLogo extends StatelessWidget {
  const SchoolLogo({
    super.key,
    this.size = 64,
    this.showBorder = true,
  });

  final double size;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * 0.24),
        border: showBorder ? Border.all(color: AppTheme.skyBorder, width: 1.2) : null,
        boxShadow: [
          BoxShadow(
            color: AppTheme.navy.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.16),
        child: Image.asset(
          SchoolConfig.logoAssetPath,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: AppTheme.softBlue,
              alignment: Alignment.center,
              child: Icon(
                Icons.school_rounded,
                size: size * 0.55,
                color: AppTheme.navy,
              ),
            );
          },
        ),
      ),
    );
  }
}
