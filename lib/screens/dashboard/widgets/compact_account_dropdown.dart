import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_palette.dart';
import '../../../models/user_model.dart';

class CompactAccountDropdown extends StatelessWidget {
  final UserModel? user;
  final VoidCallback onMyProfile;
  final VoidCallback onAccountSettings;
  final VoidCallback onPrivacyVault;
  final VoidCallback onNotifications;
  final VoidCallback onHelpSupport;
  final VoidCallback onLogout;

  const CompactAccountDropdown({
    super.key,
    required this.user,
    required this.onMyProfile,
    required this.onAccountSettings,
    required this.onPrivacyVault,
    required this.onNotifications,
    required this.onHelpSupport,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    final name = user?.name.trim() ?? 'User';
    final email = user?.email.trim() ?? 'user@raqmify.com';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';

    return Container(
      width: 224,
      decoration: BoxDecoration(
        color: palette.elevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: palette.scrim,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A. Compact Account Information Row
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.tealSoft,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    initial,
                    style: GoogleFonts.outfit(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: palette.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: palette.text,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: palette.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),
          Divider(height: 1, thickness: 1, color: palette.border),
          const SizedBox(height: 4),

          // B. Vertical Menu Column (6 items)
          _buildMenuItem(
            icon: Icons.person_outline_rounded,
            label: 'My Profile',
            iconColor: palette.primary,
            textColor: palette.text,
            palette: palette,
            onTap: onMyProfile,
          ),
          _buildMenuItem(
            icon: Icons.settings_outlined,
            label: 'Account Settings',
            iconColor: palette.primary,
            textColor: palette.text,
            palette: palette,
            onTap: onAccountSettings,
          ),
          _buildMenuItem(
            icon: Icons.lock_outline_rounded,
            label: 'Privacy Vault',
            iconColor: palette.primary,
            textColor: palette.text,
            palette: palette,
            onTap: onPrivacyVault,
          ),
          _buildMenuItem(
            icon: Icons.notifications_none_rounded,
            label: 'Notifications',
            iconColor: palette.primary,
            textColor: palette.text,
            palette: palette,
            onTap: onNotifications,
          ),
          _buildMenuItem(
            icon: Icons.help_outline_rounded,
            label: 'Help & Support',
            iconColor: palette.primary,
            textColor: palette.text,
            palette: palette,
            onTap: onHelpSupport,
          ),
          _buildMenuItem(
            icon: Icons.logout_rounded,
            label: 'Log Out',
            iconColor: palette.error,
            textColor: palette.error,
            palette: palette,
            onTap: onLogout,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required Color iconColor,
    required Color textColor,
    required AppPalette palette,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      hoverColor: palette.tealSoft.withValues(alpha: 0.4),
      splashColor: palette.tealSoft.withValues(alpha: 0.6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6.5),
        child: Row(
          children: [
            Icon(icon, size: 17, color: iconColor),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
