import 'dart:ui';

import 'package:flutter/material.dart';

import '../layout/system_bottom_inset.dart';

enum AppBottomTab {
  discover,
  calm,
  sleep,
  morning,
  profile,
}

class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
    required this.widthScale,
    required this.heightScale,
    this.blurSigma = 4,
    this.backgroundAsset,
    this.backgroundColor,
  });

  final AppBottomTab activeTab;
  final ValueChanged<AppBottomTab> onTabSelected;
  final double widthScale;
  final double heightScale;
  final double blurSigma;
  final String? backgroundAsset;
  final Color? backgroundColor;

  String getInactiveIcon(
    AppBottomTab selectedTab,
    AppBottomTab itemTab,
  ) {
    switch (selectedTab) {

      // DISCOVER SELECTED
      case AppBottomTab.discover:
        switch (itemTab) {
          case AppBottomTab.calm:
            return 'assets/images/dcu.png';
          case AppBottomTab.sleep:
            return 'assets/images/dsu.png';
          case AppBottomTab.morning:
            return 'assets/images/dmu.png';
          case AppBottomTab.profile:
            return 'assets/images/dpu.png';
          default:
            return 'assets/images/dcudc.png';
        }

      // CALM SELECTED
      case AppBottomTab.calm:
        switch (itemTab) {
          case AppBottomTab.discover:
            return 'assets/images/cdu.png';
          case AppBottomTab.sleep:
            return 'assets/images/csu.png';
          case AppBottomTab.morning:
            return 'assets/images/cmu.png';
          case AppBottomTab.profile:
            return 'assets/images/cpu.png';
          default:
            return 'assets/images/calmUnselected.png';
        }

      // SLEEP SELECTED
      case AppBottomTab.sleep:
        switch (itemTab) {
          case AppBottomTab.discover:
            return 'assets/images/sdu.png';
          case AppBottomTab.calm:
            return 'assets/images/scu.png';
          case AppBottomTab.morning:
            return 'assets/images/smu.png';
          case AppBottomTab.profile:
            return 'assets/images/spu.png';
          default:
            return 'assets/images/cpu.png';
        }

      // MORNING SELECTED
      case AppBottomTab.morning:
        switch (itemTab) {
          case AppBottomTab.discover:
            return 'assets/images/mdu.png';
          case AppBottomTab.calm:
            return 'assets/images/mcu.png';
          case AppBottomTab.sleep:
            return 'assets/images/dsu.png';
          case AppBottomTab.profile:
            return 'assets/images/mpu.png';
          default:
            return 'assets/images/mornTabIcon.png';
        }

      // PROFILE SELECTED
      case AppBottomTab.profile:
        switch (itemTab) {
          case AppBottomTab.discover:
            return 'assets/images/pdu.png';
          case AppBottomTab.calm:
            return 'assets/images/dcu.png';
          case AppBottomTab.sleep:
            return 'assets/images/dsu.png';
          case AppBottomTab.morning:
            return 'assets/images/dmu.png';
          default:
            return 'assets/images/profSele.png';
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final navBarBottomInset = appBottomNavBarBottomPadding(context);
    final useBackdropBlur = backgroundAsset == null && blurSigma > 0;

    Widget barContent = Container(
      height: kAppBottomNavBarHeight,
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(0, kAppBottomNavBarTopMargin, 0, 0),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.transparent,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(14),
          topRight: Radius.circular(14),
        ),
        image: backgroundAsset == null
            ? null
            : DecorationImage(
                image: AssetImage(backgroundAsset!),
                fit: BoxFit.cover,
              ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // DISCOVER
          _NavItem(
            icon: Icons.explore_rounded,
            activeIconAsset: 'assets/images/disSele.png',
            inactiveIconAsset: getInactiveIcon(
              activeTab,
              AppBottomTab.discover,
            ),
            activeIconWidth: 48,
            activeIconHeight: 50,
            inactiveIconWidth: 48,
            inactiveIconHeight: 50,
            active: activeTab == AppBottomTab.discover,
            onTap: () => onTabSelected(AppBottomTab.discover),
          ),

          // CALM
          _NavItem(
            icon: Icons.self_improvement_rounded,
            activeIconAsset: 'assets/images/calmTabIcon.png',
            inactiveIconAsset: getInactiveIcon(
              activeTab,
              AppBottomTab.calm,
            ),
            activeIconWidth: 42,
            activeIconHeight: 42,
            inactiveIconWidth: 42,
            inactiveIconHeight: 42,
            active: activeTab == AppBottomTab.calm,
            onTap: () => onTabSelected(AppBottomTab.calm),
          ),

          // SLEEP
          _NavItem(
            icon: Icons.nights_stay_rounded,
            activeIconAsset: 'assets/images/sleepSele.png',
            inactiveIconAsset: getInactiveIcon(
              activeTab,
              AppBottomTab.sleep,
            ),
            activeIconWidth: 43,
            activeIconHeight: 40,
            inactiveIconWidth: 43,
            inactiveIconHeight: 40,
            active: activeTab == AppBottomTab.sleep,
            onTap: () => onTabSelected(AppBottomTab.sleep),
          ),

          // MORNING
          _NavItem(
            icon: Icons.wb_sunny_rounded,
            activeIconAsset: 'assets/images/morSele.png',
            inactiveIconAsset: getInactiveIcon(
              activeTab,
              AppBottomTab.morning,
            ),
            activeIconWidth: 48,
            activeIconHeight: 50,
            inactiveIconWidth: 48,
            inactiveIconHeight: 48,
            active: activeTab == AppBottomTab.morning,
            onTap: () => onTabSelected(AppBottomTab.morning),
          ),

          // PROFILE
          _NavItem(
            icon: Icons.person_rounded,
            activeIconAsset: 'assets/images/profSele.png',
            inactiveIconAsset: getInactiveIcon(
              activeTab,
              AppBottomTab.profile,
            ),
            activeIconWidth: 45,
            activeIconHeight: 40,
            inactiveIconWidth: 45,
            inactiveIconHeight: 40,
            active: activeTab == AppBottomTab.profile,
            onTap: () => onTabSelected(AppBottomTab.profile),
          ),
        ],
      ),
    );

    if (useBackdropBlur) {
      barContent = BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: blurSigma,
          sigmaY: blurSigma,
        ),
        child: barContent,
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: navBarBottomInset),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(14),
          topRight: Radius.circular(14),
        ),
        child: barContent,
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.onTap,
    this.activeIconAsset,
    this.inactiveIconAsset,
    this.activeIconWidth = 45,
    this.activeIconHeight = 42,
    this.inactiveIconWidth = 45,
    this.inactiveIconHeight = 42,
    this.active = false,
  });

  //final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  final String? activeIconAsset;
  final String? inactiveIconAsset;
  final double activeIconWidth;
  final double activeIconHeight;
  final double inactiveIconWidth;
  final double inactiveIconHeight;

  @override
  Widget build(BuildContext context) {
    final activeColor = const Color(0xFF765D7F);
    final inactiveColor = Colors.white.withValues(alpha: 0.7);
    final currentIconWidth = active ? activeIconWidth : inactiveIconWidth;
    final currentIconHeight = active ? activeIconHeight : inactiveIconHeight;
    final fallbackIconSize = currentIconWidth > currentIconHeight
        ? currentIconWidth
        : currentIconHeight;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 45,
              child: Center(
                child: active && activeIconAsset != null
                    ? Image.asset(
                        activeIconAsset!,
                        width: activeIconWidth,
                        height: activeIconHeight,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          icon,
                          size: fallbackIconSize,
                          color: activeColor,
                        ),
                      )
                    : !active && inactiveIconAsset != null
                    ? Image.asset(
                        inactiveIconAsset!,
                        width: inactiveIconWidth,
                        height: inactiveIconHeight,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          icon,
                          size: fallbackIconSize,
                          color: inactiveColor,
                        ),
                      )
                    : Icon(
                        icon,
                        size: 42,
                        color: active ? activeColor : inactiveColor,
                      ),
              ),
            ),
            const SizedBox(height: 6),
            if (active)
              Container(
                width: 59,
                height: 3,
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: BorderRadius.circular(12),
                ),
              )
            else
              const SizedBox(height: 3),
          ],
        ),
      ),
    );
  }
}
