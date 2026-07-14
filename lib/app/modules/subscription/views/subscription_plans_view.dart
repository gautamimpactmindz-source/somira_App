import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../controllers/subscription_controller.dart';
import '../services/google_play_billing_service.dart';
import '../../onboarding/controllers/onboarding_controller.dart';
import '../../onboarding/models/onboarding_need.dart';
import '../../onboarding/views/widgets/terms_and_privacy_text.dart';
import '../../tabs/views/tabs_root_view.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/app_bottom_nav_bar.dart';

class SubscriptionPlansView extends GetView<SubscriptionController> {
  const SubscriptionPlansView({super.key});

  static const _planTileWidth = 328.0;
  static const _planTileHeightAnnual = 156.0;
  static const _planTileHeightMonthly = 109.0;
  static const _planTileRadius = 18.0;
  static const _planTileBorderWidth = 0.5;
  static const _planPurple = Color(0xFF7C5FAE);
  static const _planTileHorizontalInset = 23.0;
  static const _features = [
    'Calm your mind anytime',
    'Deeper Sleep, Effortlessly',
    'Endless non-looping sound journeys',
    'Gently wake-up & morning rituals',
  ];

  @override
  Widget build(BuildContext context) {
    final onboardingController = Get.isRegistered<OnboardingController>()
        ? Get.find<OnboardingController>()
        : null;

    void navigateToTargetTab() {
      if (onboardingController == null) {
        OnboardingController.disposeRegistered();
        Get.offAll(() => const TabsRootView(initialTab: AppBottomTab.calm));
        return;
      }
      onboardingController.completeOnboardingAndEnterApp();
    }

    Widget buildContent({required bool isNight, required Color primary}) {
      return AppBackground.custom(
        backgroundAsset: isNight
            ? 'assets/images/nightBck.png'
            : 'assets/images/homeBCK.png',
        overlayGradient: isNight
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x22000000), Color(0x44000000)],
              )
            : null,
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final widthScale = constraints.maxWidth / 375.0;
              final heightScale = constraints.maxHeight / 812.0;
              final billing = controller.billingService;
              final textPrimary = isNight
                  ? Colors.white
                  : AppColors.subscriptionTextPrimary;
              final textSecondary = textPrimary.withValues(alpha: 0.82);

              return Column(
                children: [
                  _SubscriptionTopBar(
                    titleColor: textPrimary,
                    iconColor: isNight ? Colors.white : primary,
                    onBackPressed: Get.back,
                    onClosePressed: Get.back,
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        _planTileHorizontalInset * widthScale,
                        8 * heightScale,
                        _planTileHorizontalInset * widthScale,
                        24 * heightScale,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Sleep Deeper Wake Lighter',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 22 * widthScale,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                              color: textPrimary,
                            ),
                          ),
                          SizedBox(height: 10 * heightScale),
                          Text(
                            'Start your 7-days free trial. Cancel anytime.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13 * widthScale,
                              fontWeight: FontWeight.w400,
                              height: 1.35,
                              color: textSecondary,
                            ),
                          ),
                          SizedBox(height: 22 * heightScale),
                          for (final feature in _features) ...[
                            _FeatureRow(
                              text: feature,
                              widthScale: widthScale,
                              textColor: textPrimary,
                            ),
                            SizedBox(height: 12 * heightScale),
                          ],
                          SizedBox(height: 10 * heightScale),
                          Obx(() {
                            final selected = controller.selectedPlan.value;
                            final yearly = billing.yearlyPlan.value;
                            final monthly = billing.monthlyPlan.value;
                            final yearlyPrice = _formatPlanPrice(
                              yearly?.price ?? '\$39.99',
                              isAnnual: true,
                            );
                            final monthlyPrice = _formatPlanPrice(
                              monthly?.price ?? '\$6.99',
                              isAnnual: false,
                            );
                            final savingsPercent = _annualSavingsPercent(
                              yearly,
                              monthly,
                            );

                            return Column(
                              children: [
                                Center(
                                  child: _PlanOptionCard(
                                    widthScale: widthScale,
                                    heightScale: heightScale,
                                    isSelected:
                                        selected == SubscriptionPlanType.annual,
                                    isAnnual: true,
                                    title: 'Annual Plan',
                                    trialLabel: '7 Days Free',
                                    priceLabel: yearlyPrice,
                                    textColor: AppColors.textDark,
                                    savingsLabel: savingsPercent == null
                                        ? null
                                        : '(Save $savingsPercent% with Annual)',
                                    onTap: () => controller.selectPlan(
                                      SubscriptionPlanType.annual,
                                    ),
                                  ),
                                ),
                                SizedBox(height: 14 * heightScale),
                                Center(
                                  child: _PlanOptionCard(
                                    widthScale: widthScale,
                                    heightScale: heightScale,
                                    isSelected:
                                        selected ==
                                        SubscriptionPlanType.monthly,
                                    isAnnual: false,
                                    title: 'Monthly Plan',
                                    trialLabel: '7 Days Free',
                                    priceLabel: monthlyPrice,
                                    textColor: AppColors.textDark,
                                    onTap: () => controller.selectPlan(
                                      SubscriptionPlanType.monthly,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                          SizedBox(height: 28 * heightScale),
                          Center(
                            child: GestureDetector(
                              onTap: () async {
                                if (!controller.canStartSelectedPurchase &&
                                    !billing.hasActiveSubscription.value) {
                                  return;
                                }
                                if (billing.hasActiveSubscription.value) {
                                  navigateToTargetTab();
                                  return;
                                }
                                await controller.startSubscriptionPurchase();
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                width: 281 * widthScale,
                                height: 50 * heightScale,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    width: 0.8,
                                  ),
                                  gradient: const LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [
                                      Color(0xFFE4D9F3),
                                      Color(0xFFF4EBFA),
                                    ],
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Obx(
                                  () => Text(
                                    billing.hasActiveSubscription.value
                                        ? 'Continue'
                                        : billing.isLoading.value
                                        ? 'Preparing plans...'
                                        : billing.isPurchasing.value
                                        ? 'Processing...'
                                        : !billing.isStoreAvailable.value
                                        ? 'App Store Billing'
                                        : 'Start Free Trial',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 15 * widthScale,
                                      fontWeight: FontWeight.w500,
                                      color: textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 14 * heightScale),
                          Text(
                            'Cancel anytime!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13 * widthScale,
                              fontWeight: FontWeight.w500,
                              color: textPrimary,
                            ),
                          ),
                          SizedBox(height: 18 * heightScale),
                          Text(
                            'After 7 days, your subscription will auto-renew. '
                            'You can cancel anytime in App Store or Google Play.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11 * widthScale,
                              fontWeight: FontWeight.w400,
                              height: 1.45,
                              color: textSecondary,
                            ),
                          ),
                          SizedBox(height: 14 * heightScale),
                          TermsAndPrivacyText(
                            widthScale: widthScale,
                            fontSize: 11,
                            textColor: textPrimary,
                          ),
                          if (billing.statusMessage.value.isNotEmpty) ...[
                            SizedBox(height: 12 * heightScale),
                            Obx(
                              () => Text(
                                billing.statusMessage.value,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11 * widthScale,
                                  color: textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );
    }

    return Scaffold(
      body: onboardingController == null
          ? buildContent(
              isNight: false,
              primary: AppColors.subscriptionTextPrimary,
            )
          : Obx(() {
              final isNight =
                  onboardingController.currentVisualTheme ==
                  OnboardingVisualTheme.night;
              final primary = isNight
                  ? Colors.white
                  : AppColors.subscriptionTextPrimary;
              return buildContent(isNight: isNight, primary: primary);
            }),
    );
  }

  int? _annualSavingsPercent(ProductDetails? yearly, ProductDetails? monthly) {
    if (yearly == null || monthly == null) return 52;
    final monthlyAmount = BillingService.effectiveRawPrice(monthly);
    final yearlyAmount = BillingService.effectiveRawPrice(yearly);
    if (monthlyAmount <= 0 || yearlyAmount <= 0) return null;
    final annualizedMonthly = monthlyAmount * 12;
    if (annualizedMonthly <= yearlyAmount) return null;
    return (((annualizedMonthly - yearlyAmount) / annualizedMonthly) * 100)
        .round();
  }

  String _formatPlanPrice(String price, {required bool isAnnual}) {
    final trimmed = price.trim();
    if (trimmed.contains('/')) return trimmed;
    return isAnnual ? '$trimmed/year' : '$trimmed/month';
  }
}

class _SubscriptionTopBar extends StatelessWidget {
  const _SubscriptionTopBar({
    required this.titleColor,
    required this.iconColor,
    required this.onBackPressed,
    required this.onClosePressed,
  });

  final Color titleColor;
  final Color iconColor;
  final VoidCallback onBackPressed;
  final VoidCallback onClosePressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 135,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/appBar.png'),
            fit: BoxFit.fill,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: 70,
              left: 30,
              child: _CircleIconButton(
                icon: Icons.chevron_left_rounded,
                iconColor: iconColor,
                onPressed: onBackPressed,
              ),
            ),
            Positioned(
              top: 70,
              right: 30,
              child: _CircleIconButton(
                icon: Icons.close_rounded,
                iconColor: iconColor,
                iconSize: 20,
                isCircle: false,
                onPressed: onClosePressed,
              ),
            ),
            Positioned(
              top: 77,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  'Subscription Plans',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.iconColor,
    required this.onPressed,
    this.iconSize = 18,
    this.isCircle = true,
  });

  final IconData icon;
  final Color iconColor;
  final VoidCallback onPressed;
  final double iconSize;
  final bool isCircle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: isCircle
          ? BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.4),
                width: 0.8,
              ),
            )
          : null,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: iconColor),
        iconSize: iconSize,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.text,
    required this.widthScale,
    required this.textColor,
  });

  final String text;
  final double widthScale;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.asset(
          'assets/images/tickMark.png',
          width: 18 * widthScale,
          height: 18 * widthScale,
          fit: BoxFit.contain,
        ),
        SizedBox(width: 10 * widthScale),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 15 * widthScale,
              fontWeight: FontWeight.w500,
              height: 1.25,
              color: textColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlanOptionCard extends StatelessWidget {
  const _PlanOptionCard({
    required this.widthScale,
    required this.heightScale,
    required this.isSelected,
    required this.isAnnual,
    required this.title,
    required this.trialLabel,
    required this.priceLabel,
    required this.textColor,
    required this.onTap,
    this.savingsLabel,
  });

  final double widthScale;
  final double heightScale;
  final bool isSelected;
  final bool isAnnual;
  final String title;
  final String trialLabel;
  final String priceLabel;
  final Color textColor;
  final String? savingsLabel;
  final VoidCallback onTap;

  static const _annualFill = Color(0xFFEDE5FB);
  static const _bestValueBg = Color(0xFFBBACF6);

  @override
  Widget build(BuildContext context) {
    final tileWidth = SubscriptionPlansView._planTileWidth * widthScale;
    final tileHeight =
        (isAnnual
            ? SubscriptionPlansView._planTileHeightAnnual
            : SubscriptionPlansView._planTileHeightMonthly) *
        heightScale;
    final tileRadius = SubscriptionPlansView._planTileRadius * widthScale;
    final planColor = SubscriptionPlansView._planPurple;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            width: tileWidth,
            height: tileHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(tileRadius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (!isSelected)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.01),
                          borderRadius: BorderRadius.circular(tileRadius),
                          border: Border.all(
                            color: Colors.white,
                            width: SubscriptionPlansView._planTileBorderWidth,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.01),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xFFEDE5FB),
                          borderRadius: BorderRadius.circular(tileRadius),
                          border: Border.all(
                            color: planColor,
                            width: SubscriptionPlansView._planTileBorderWidth,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      18 * widthScale,
                      (isAnnual ? 38 : 15) * heightScale,
                      18 * widthScale,
                      isAnnual ? 8 * heightScale : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _PlanSelectorDot(
                              selected: isSelected,
                              widthScale: widthScale,
                            ),
                            SizedBox(width: 12 * widthScale),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 18 * widthScale,
                                      fontWeight: FontWeight.w600,
                                      height: 22 / 18,
                                      color: planColor,
                                    ),
                                  ),
                                  SizedBox(height: 8 * heightScale),
                                  Text(
                                    trialLabel,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13 * widthScale,
                                      fontWeight: FontWeight.w500,
                                      height: 16 / 13,
                                      color: planColor,
                                    ),
                                  ),
                                  SizedBox(height: 8 * heightScale),
                                  Text(
                                    priceLabel,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 18 * widthScale,
                                      fontWeight: FontWeight.w700,
                                      height: 22 / 18,
                                      color: planColor,
                                    ),
                                  ),
                                  if (savingsLabel != null) ...[
                                    SizedBox(height: 2 * heightScale),
                                    Container(
                                      // height: 25 * heightScale,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12 * widthScale,
                                        vertical: 6 * heightScale,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.centerRight,
                                          end: Alignment.centerLeft,
                                          colors: [
                                            Color(0xFFD8BFF4),
                                            Color(0xFFB4A7F7),
                                          ],
                                        ),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1,
                                        ),
                                        borderRadius: BorderRadius.circular(22),
                                      ),

                                      child: Text(
                                        savingsLabel!,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 11 * widthScale,
                                          fontStyle: FontStyle.italic,
                                          fontWeight: FontWeight.w400,
                                          height: 13 / 11,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isAnnual)
            Positioned(
              top: 0,
              left: 27 * widthScale,
              child: Container(
                width: 101 * widthScale,
                height: 23 * heightScale,
                decoration: BoxDecoration(
                  color: _bestValueBg,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(11 * widthScale),
                    bottomRight: Radius.circular(11 * widthScale),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  'BEST VALUE',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11 * widthScale,
                    fontWeight: FontWeight.w500,
                    height: 13 / 11,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlanSelectorDot extends StatelessWidget {
  const _PlanSelectorDot({required this.selected, required this.widthScale});

  final bool selected;
  final double widthScale;

  @override
  Widget build(BuildContext context) {
    final size = 20 * widthScale;
    if (selected) {
      return Image.asset(
        'assets/images/tickMark.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: SubscriptionPlansView._planPurple, width: 1),
      ),
    );
  }
}
