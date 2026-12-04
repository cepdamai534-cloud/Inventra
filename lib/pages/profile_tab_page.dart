
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/dashboard_controller.dart';
import '../widgets/profile_avatar.dart';

class ProfileTabPage extends StatelessWidget {
  const ProfileTabPage({super.key, required this.controller});

  final DashboardController controller;

  static const Color primary = Color(0xFF2563EB);
  static const Color background = Color(0xFFF4F7FB);
  static const Color textDark = Color(0xFF172033);
  static const Color textMuted = Color(0xFF64748B);
  static const Color borderColor = Color(0xFFE6ECF4);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Obx(() {
          final name = controller.username.value.trim().isEmpty
              ? 'damai'
              : controller.username.value.trim();

          final email = controller.email.value.trim().isEmpty
              ? 'damai@gmail.com'
              : controller.email.value.trim();

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
            children: [
              // =========================
              // HEADER
              // =========================
              const Text(
                'Profil',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: textDark,
                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Informasi akun dan inventaris Anda',
                style: TextStyle(
                  fontSize: 14,
                  color: textMuted,
                ),
              ),

              const SizedBox(height: 24),

              // =========================
              // PROFILE HEADER CARD
              // =========================
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF64748B).withOpacity(0.06),
                      blurRadius: 18,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Avatar
                    ProfileAvatar(
                      name: name,
                      imagePath: controller.profileAvatarPath,
                      size: 86,
                    ),

                    const SizedBox(height: 16),

                    // Name
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: textDark,
                        letterSpacing: -0.4,
                      ),
                    ),

                    const SizedBox(height: 5),

                    // Email
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: textMuted,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Active Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            color: primary,
                            size: 15,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Akun Aktif',
                            style: TextStyle(
                              color: primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // =========================
              // ACCOUNT INFORMATION
              // =========================
              Container(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF64748B).withOpacity(0.04),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Informasi Akun',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textDark,
                      ),
                    ),

                    const SizedBox(height: 14),

                    _ProfileRow(
                      icon: Icons.person_outline_rounded,
                      label: 'Nama User',
                      value: name,
                    ),

                    const Divider(
                      height: 1,
                      color: Color(0xFFF1F5F9),
                    ),

                    _ProfileRow(
                      icon: Icons.email_outlined,
                      label: 'Alamat Email',
                      value: email,
                    ),

                    const Divider(
                      height: 1,
                      color: Color(0xFFF1F5F9),
                    ),

                    _ProfileRow(
                      icon: Icons.apps_rounded,
                      label: 'Aplikasi',
                      value: 'Inventra',
                    ),

                    const Divider(
                      height: 1,
                      color: Color(0xFFF1F5F9),
                    ),

                    _ProfileRow(
                      icon: Icons.inventory_2_outlined,
                      label: 'Total Produk',
                      value: '${controller.products.length} produk',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // =========================
              // REFRESH BUTTON
              // =========================
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: controller.reloadSessionAndData,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    size: 20,
                  ),
                  label: const Text(
                    'Refresh Data',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    backgroundColor: Colors.white,
                    side: const BorderSide(
                      color: Color(0xFFBFDBFE),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // =========================
              // LOGOUT BUTTON
              // =========================
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: controller.logout,
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 20,
                  ),
                  label: const Text(
                    'Logout',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    backgroundColor: const Color(0xFFFFF7F7),
                    side: const BorderSide(
                      color: Color(0xFFFECACA),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ======================================================
// PROFILE INFORMATION ROW
// ======================================================

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Icon Container
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF2563EB),
              size: 19,
            ),
          ),

          const SizedBox(width: 12),

          // Label
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Value
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF172033),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
