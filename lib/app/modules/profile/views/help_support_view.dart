import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../terms&privacy/contact_us_view.dart';
import '../../terms&privacy/privacy_view.dart';
import '../../terms&privacy/terms_view.dart';

class HelpSupportView extends StatelessWidget {
  const HelpSupportView({super.key});

  static const _contactIconAsset = 'assets/images/contact.png';
  static const _glassBackAsset = 'assets/images/glassBack.png';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground.custom(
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
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final widthScale = constraints.maxWidth / 375.0;
              final heightScale = constraints.maxHeight / 812.0;

              return Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: CustomTopAppBar(
                      title: 'Help & Support',
                      onBackPressed: Get.back,
                      titleColor: AppColors.textDark,
                      backIconColor: AppColors.textDark,
                    ),
                  ),
                  Positioned(
                    top: 121 * heightScale,
                    left: 10 * widthScale,
                    right: 10 * widthScale,
                    bottom: 24 * heightScale,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: _HelpGlassCard(
                        widthScale: widthScale,
                        child: Column(
                          children: [
                            SizedBox(height: 12 * heightScale),
                            _HelpRow(
                              widthScale: widthScale,
                              iconAsset: _contactIconAsset,
                              title: 'Contact Us',
                              showChevron: true,
                              onTap: () => Get.to(() => const ContactUsView()),
                            ),
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.textPrimary
                                  .withValues(alpha: 0.28),
                            ),
                            _HelpRow(
                              widthScale: widthScale,
                              icon: Icons.description_outlined,
                              title: 'Terms & Conditions',
                              showChevron: true,
                              onTap: () => Get.to(() => const TermsView()),
                            ),
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.textPrimary
                                  .withValues(alpha: 0.28),
                            ),
                            _HelpRow(
                              widthScale: widthScale,
                              icon: Icons.info_outline_rounded,
                              title: 'Privacy Policies',
                              showChevron: true,
                              onTap: () =>
                                  Get.to(() => const PrivacyPolicyView()),
                            ),
                            SizedBox(height: 12 * heightScale),
                          ],
                        ),
                      ),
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

class _HelpGlassCard extends StatelessWidget {
  const _HelpGlassCard({
    required this.widthScale,
    required this.child,
  });

  final double widthScale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: 25 * widthScale,
            vertical: 10 * widthScale,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            image: const DecorationImage(
              image: AssetImage(HelpSupportView._glassBackAsset),
              fit: BoxFit.fill,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _HelpRow extends StatelessWidget {
  const _HelpRow({
    required this.widthScale,
    this.icon,
    this.iconAsset,
    required this.title,
    this.subtitle,
    this.showChevron = true,
    this.onTap,
  }) : assert(icon != null || iconAsset != null);

  final double widthScale;
  final IconData? icon;
  final String? iconAsset;
  final String title;
  final String? subtitle;
  final bool showChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 16 * widthScale),
          child: Row(
            children: [
              Container(
                width: 27 * widthScale,
                height: 27 * widthScale,
                decoration: BoxDecoration(
                  color: AppColors.subscriptionAccent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: iconAsset != null
                    ? Image.asset(
                        iconAsset!,
                        width: 14 * widthScale,
                        height: 14 * widthScale,
                        fit: BoxFit.contain,
                      )
                    : Icon(
                        icon,
                        size: 14 * widthScale,
                        color: AppColors.subscriptionAccent,
                      ),
              ),
              SizedBox(width: 14 * widthScale),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14 * widthScale,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                    // if (subtitle != null) ...[
                    //   SizedBox(height: 4 * widthScale),
                    //   Text(
                    //     subtitle!,
                    //     style: TextStyle(
                    //       fontFamily: 'Inter',
                    //       fontSize: 13 * widthScale,
                    //       fontWeight: FontWeight.w400,
                    //       color: AppColors.textPrimary,
                    //     ),
                    //   ),
                    // ],
                  ],
                ),
              ),
              if (showChevron)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22 * widthScale,
                  color: AppColors.textDark.withValues(alpha: 0.85),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
