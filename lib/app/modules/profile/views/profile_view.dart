import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/shimmer_network_image.dart';
import '../../../app.dart';
import '../controllers/profile_controller.dart';

const _kAvatarPlaceholderGrey = Color(0xFF9E9E9E);

Widget _profileAvatar(String? urlRaw, double widthScale) {
  final url = urlRaw?.trim();
  final useNetwork = url != null &&
      (url.startsWith('https://') || url.startsWith('http://'));
  final size = 105 * widthScale;
  Widget greyFill() => ColoredBox(
        color: _kAvatarPlaceholderGrey,
        child: SizedBox(width: size, height: size),
      );
  if (useNetwork) {
    return ShimmerNetworkImage(
      imageUrl: url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      tone: AppShimmerTone.muted,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => greyFill(),
    );
  }
  return greyFill();
}

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ProfileController>(
      init: Get.put(ProfileController(), permanent: true),
      builder: (controller) => AppBackground.custom(
        backgroundAsset: 'assets/images/homeBCK.png',
        overlayGradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0x00000000)],
        ),
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final widthScale = constraints.maxWidth / 375.0;
              final heightScale = constraints.maxHeight / 812.0;
              const primary = Color(0xFF41388C);
              const lineColor = Color(0x33FFFFFF);

              return Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      height: 135 * heightScale,
                      decoration: BoxDecoration(
                        image: const DecorationImage(
                          image: AssetImage('assets/images/appBar.png'),
                          fit: BoxFit.fill,
                        ),
                      ),
                      alignment: Alignment.bottomCenter,
                      padding: EdgeInsets.only(bottom: 30 * heightScale),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'My Profile',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16 * widthScale,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                          if (controller.isLoggedIn) ...[
                            SizedBox(width: 6 * widthScale),
                            GestureDetector(
                              onTap: () async {
                                await controller.refreshUser();
                                if (!controller.isLoggedIn) return;
                                Get.toNamed(AppRoutes.editProfile);
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Image.asset(
    'assets/images/editIcon.png',
    width: 14 * widthScale,
    height: 14 * widthScale,
    fit: BoxFit.contain,
  ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 125 * heightScale,
                    left: 0,
                    right: 0,
                    child: Column(
                      children: [
                        if (controller.loading && controller.isLoggedIn)
                          SizedBox(
                            height: 32 * widthScale,
                            width: 32 * widthScale,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF463F93),
                            ),
                          )
                        else
                          Text(
                            controller.displayName,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 31 * widthScale,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                        if (controller.displaySubtitle.isNotEmpty) ...[
                          SizedBox(height: 2 * heightScale),
                          Text(
                            "Your calm space",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 18 * widthScale,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                        ],
                        SizedBox(height: 18 * heightScale),
                        Container(
                          width: 105 * widthScale,
                          height: 105 * widthScale,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1),
                          ),
                          child: ClipOval(
                            child: _profileAvatar(
                              controller.user?.profileImageUrl,
                              widthScale,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 345 * heightScale,
                    left: 20 * widthScale,
                    right: 20 * widthScale,
                    child: _SectionCard(
                      title: 'Your Experience',
                      primary: primary,
                      lineColor: lineColor,
                      rows: [
                        _SectionRowData(
                          iconAsset: 'assets/images/subs.png',
                          label: controller.isLoggedIn && controller.isSubscribed
                              ? 'Manage Subscription'
                              : 'Subscription',
                          onTap: () => Get.toNamed(AppRoutes.subscriptionPlans),
                        ),
                        _SectionRowData(
                          iconAsset: 'assets/images/prefs.png',
                          label: 'Preferences',
                          onTap: () => Get.toNamed(
                            AppRoutes.onboardingScreen4,
                            arguments: const {'fromProfile': true},
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 520 * heightScale,
                    left: 20 * widthScale,
                    right: 20 * widthScale,
                    child: _SectionCard(
                      title: 'Account',
                      primary: primary,
                      lineColor: lineColor,
                      rows: [
                        _SectionRowData(
                          icon: Icons.info_outline_rounded,
                          iconColor: AppColors.textDark,
                          label: 'Help',
                          onTap: () => Get.toNamed(AppRoutes.helpSupport),
                        ),
                        _SectionRowData(
                          icon: Icons.power_settings_new_rounded,
                          iconColor: AppColors.textDark,
                          label: controller.isLoggedIn ? 'Logout' : 'LogIn',
                          onTap: () async {
                            final c = Get.find<ProfileController>();
                            if (!c.isLoggedIn) {
                              Get.toNamed(AppRoutes.onboardingLogin);
                              return;
                            }
                            await c.logOut();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.primary,
    required this.lineColor,
    required this.rows,
  });

  final String title;
  final Color primary;
  final Color lineColor;
  final List<_SectionRowData> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withValues(alpha: 0.18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: primary,
            ),
          ),
          const SizedBox(height: 10),
          ...rows.asMap().entries.map((entry) {
            final index = entry.key;
            final row = entry.value;
            final isLast = index == rows.length - 1;

            return Column(
              children: [
                SizedBox(height: 10),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: row.onTap,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Container(
                            width: 27,
                            height: 27,
                            decoration: BoxDecoration(
                              color: AppColors.subscriptionAccent
                                  .withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: row.icon != null
                                ? Icon(
                                    row.icon,
                                    size: 15,
                                    color: row.iconColor ??
                                        AppColors.subscriptionAccent,
                                  )
                                : Image.asset(
                                    row.iconAsset!,
                                    width: 16,
                                    height: 15,
                                    fit: BoxFit.contain,
                                  ),
                          ),
                          const SizedBox(width: 14),
                          Text(
                            row.label,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!isLast) ...[
                  const SizedBox(height: 12),
                  Container(height: 1, color: lineColor),
                  const SizedBox(height: 12),
                ],
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _SectionRowData {
  const _SectionRowData({
    this.icon,
    this.iconAsset,
    this.iconColor,
    required this.label,
    this.onTap,
  }) : assert(icon != null || iconAsset != null);

  final IconData? icon;
  final String? iconAsset;
  final Color? iconColor;
  final String label;
  final VoidCallback? onTap;
}
