import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';

/// Small round avatar shown at the right of every app bar in the design.
class AvatarButton extends StatelessWidget {
  const AvatarButton({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final initial = (user == null || user.fullName.isEmpty)
        ? null
        : user.fullName[0];
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.imageSurface,
        child: initial == null
            ? const Icon(Icons.person, color: AppColors.primary, size: 20)
            : Text(
                initial.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}
