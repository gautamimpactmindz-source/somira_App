import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class GlassActionDialog extends StatelessWidget {
  const GlassActionDialog({
    super.key,
    required this.title,
    required this.message,
    required this.primaryText,
    required this.onPrimaryTap,
    this.showPrimaryButton = true,
    this.secondaryText,
    this.onSecondaryTap,
  });

  final String title;
  final String message;
  final String primaryText;
  final VoidCallback onPrimaryTap;
  final bool showPrimaryButton;

  final String? secondaryText;
  final VoidCallback? onSecondaryTap;

  static Future<void> show({
    required String title,
    required String message,
    required String primaryText,
    required VoidCallback onPrimaryTap,
    String? secondaryText,
    VoidCallback? onSecondaryTap,
    bool barrierDismissible = true,
  }) {
    return Get.dialog(
      GlassActionDialog(
        title: title,
        message: message,
        primaryText: primaryText,
        onPrimaryTap: onPrimaryTap,
        secondaryText: secondaryText,
        onSecondaryTap: onSecondaryTap,
      ),
      barrierDismissible: barrierDismissible,
    );
  }

  /// Glass popup without actions; closes automatically after [duration].
  static Future<void> showTransient({
    required String title,
    required String message,
    Duration duration = const Duration(seconds: 3),
    bool barrierDismissible = false,
  }) {
    return Get.dialog(
      _TransientGlassDialogHost(
        duration: duration,
        child: GlassActionDialog(
          title: title,
          message: message,
          primaryText: '',
          onPrimaryTap: () {},
          showPrimaryButton: false,
        ),
      ),
      barrierDismissible: barrierDismissible,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: const Color(0x4DFFFFFF),
              border: Border.all(
                color: const Color(0xCCFFFFFF),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 24,
                  spreadRadius: -4,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF41388C),
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                    color: Color(0xFF574E9B),
                  ),
                ),
                if (showPrimaryButton) ...[
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onPrimaryTap,
                        borderRadius: BorderRadius.circular(20),
                        child: Ink(
                          height: 46,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: const LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                Color(0xFF5A4EE4),
                                Color(0xFFB582E5),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.18),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              primaryText,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],

                if (secondaryText != null) ...[
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: onSecondaryTap ?? () => Get.back<void>(),
                    child: Text(
                      secondaryText!,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF574E9B),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransientGlassDialogHost extends StatefulWidget {
  const _TransientGlassDialogHost({
    required this.duration,
    required this.child,
  });

  final Duration duration;
  final Widget child;

  @override
  State<_TransientGlassDialogHost> createState() =>
      _TransientGlassDialogHostState();
}

class _TransientGlassDialogHostState extends State<_TransientGlassDialogHost> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.duration, () {
      if (!mounted) return;
      if (Get.isDialogOpen == true) {
        Get.back<void>();
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}