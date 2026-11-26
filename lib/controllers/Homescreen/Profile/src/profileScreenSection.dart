import 'package:exotic/features/help/content_screens.dart';
import 'package:exotic/controllers/Homescreen/EditProfile/editProfile.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:exotic/data/providers/user_provider.dart';

// ─── Brand tokens ─────────────────────────────────────────────────────────────
const _kBrandPrimary = Color(0xFF7C3AED);
const _kBrandSecondary = Color(0xFF9747FF);

class ProfileScreenSection extends StatelessWidget {
  const ProfileScreenSection({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;
    final theme = Theme.of(context);

    return Column(
      children: [
        // ── Hero Header ──────────────────────────────────────────────────────
        ProfileHeader(user: user, theme: theme),
        const SizedBox(height: 2),
        // ── Quick-action grid ────────────────────────────────────────────────
        ProfileQuickActionsGrid(),
      ],
    );
  }
}

// ─── Header Section ───────────────────────────────────────────────────────────
class ProfileHeader extends StatelessWidget {
  final dynamic user;
  final ThemeData theme;

  const ProfileHeader({super.key, required this.user, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 48, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kBrandPrimary, _kBrandSecondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar with ring
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.6),
                width: 2.5,
              ),
            ),
            child: CircleAvatar(
              radius: 34,
              backgroundColor: Colors.white,
              foregroundImage:
                  user != null && user.profilePhotoUrl.isNotEmpty
                      ? NetworkImage(user.profilePhotoUrl)
                      : null,
              onForegroundImageError:
                  user != null && user.profilePhotoUrl.isNotEmpty ? (_, __) {} : null,
              // Initials fallback (also shown while the photo loads / if it fails)
              child: Text(
                _initials(user?.firstName, user?.lastName),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _kBrandSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Name & email
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user != null
                      ? "${user.firstName} ${user.lastName}".trim()
                      : "Guest User",
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? "Sign in to view info",
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.75),
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Edit button
          GestureDetector(
            onTap:
                () => context.push('/dynamicRoute', extra: () => EditProfile()),
            child: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.edit_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Quick Actions (Flipkart-style 2 × 2 tiles) ───────────────────────────────
class ProfileQuickActionsGrid extends StatelessWidget {
  const ProfileQuickActionsGrid({super.key});

  static const _items = [
    (Icons.inventory_2_outlined, 'Orders', '/orderList'),
    (Icons.favorite_border_rounded, 'Wishlist', '/wishlist'),
    (Icons.location_on_outlined, 'Addresses', '/viewAddress'),
    (Icons.headset_mic_outlined, 'Help Center', 'help'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 3.4,
        children: _items.map((item) {
          final (icon, label, route) = item;
          return _QuickActionTile(
            icon: icon,
            label: label,
            onTap: () => route == 'help' ? openContentPage(context, 'help') : context.push(route),
          );
        }).toList(),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(icon, color: _kBrandPrimary, size: 21),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF111827)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _initials(String? first, String? last) {
  final a = (first ?? '').trim();
  final b = (last ?? '').trim();
  final i = '${a.isNotEmpty ? a[0] : ''}${b.isNotEmpty ? b[0] : ''}'.toUpperCase();
  return i.isEmpty ? 'X' : i;
}
