import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../shared/routing/app_route_observer.dart';
import '../../../shared/validation/input_validators.dart';
import '../../../shared/validation/prevent_double_space_period_formatter.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/custom_top_app_bar.dart';
import '../../../shared/widgets/shimmer_network_image.dart';
import '../controllers/edit_profile_controller.dart';

class EditProfileView extends StatefulWidget {
  const EditProfileView({super.key});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> with RouteAware {
  EditProfileController get controller => Get.find<EditProfileController>();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  void _clearOnLeave() {
    if (Get.isRegistered<EditProfileController>()) {
      Get.find<EditProfileController>().resetFormState();
    }
  }

  @override
  void didPushNext() => _clearOnLeave();

  @override
  void didPop() => _clearOnLeave();

  @override
  Widget build(BuildContext context) {
    if (!controller.hasAccessToken) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return GetBuilder<EditProfileController>(
      builder: (c) => Scaffold(
        resizeToAvoidBottomInset: false,
        body: MediaQuery.removeViewInsets(
          removeBottom: true,
          context: context,
          child: AppBackground.custom(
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
                  final w = constraints.maxWidth / 375.0;
                  final h = constraints.maxHeight / 812.0;
                  const primary = Color(0xFF474094);

                  return Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: CustomTopAppBar(
                          title: 'Edit Profile',
                          onBackPressed: Get.back,
                          titleColor: primary,
                          backIconColor: primary,
                          contentTopOffset: 5,
                        ),
                      ),
                      Positioned(
                        top: 122 * h,
                        left: 0,
                        right: 0,
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(
                            20 * w,
                            10 * h,
                            20 * w,
                            24 * h,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Profile photo',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 18 * w,
                                  fontWeight: FontWeight.w600,
                                  color: primary,
                                ),
                              ),
                              SizedBox(height: 16 * h),
                              Center(
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: c.saving
                                        ? null
                                        : () => c.openImageSourceSheet(),
                                    customBorder: const CircleBorder(),
                                    child: Ink(
                                      width: 112 * w,
                                      height: 112 * w,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: const Color(0xFFCFC7F2)
                                            .withValues(alpha: 0.85),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.75,
                                          ),
                                          width: 2,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x22000000),
                                            blurRadius: 12,
                                            offset: Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: ClipOval(
                                        child: _AvatarPreview(controller: c),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(height: 8 * h),
                              Text(
                                'Tap to update photo (gallery or camera)',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13 * w,
                                  fontWeight: FontWeight.w400,
                                  color: primary.withValues(alpha: 0.65),
                                ),
                              ),
                              SizedBox(height: 28 * h),
                              _LabeledField(
                                label: 'Name',
                                controller: c.nameController,
                                widthScale: w,
                                heightScale: h,
                                keyboardType: TextInputType.name,
                                enabled: !c.saving,
                                maxLength:
                                    InputValidators.editProfileNameMaxLength,
                                errorText: c.nameError,
                              ),
                              SizedBox(height: 18 * h),
                              _LabeledField(
                                label: 'Email',
                                controller: c.emailController,
                                widthScale: w,
                                heightScale: h,
                                keyboardType: TextInputType.emailAddress,
                                enabled: false,
                              ),
                              SizedBox(height: 32 * h),
                              SizedBox(
                                height: 52 * h,
                                child: ElevatedButton(
                                  onPressed: c.saving ? null : c.save,
                                  style: ElevatedButton.styleFrom(
                                    elevation: 0,
                                    backgroundColor: const Color(0xFF5A4EE4),
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor:
                                        const Color(0xFF5A4EE4).withValues(
                                      alpha: 0.5,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                  ),
                                  child: c.saving
                                      ? SizedBox(
                                          height: 22 * w,
                                          width: 22 * w,
                                          child:
                                              const CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(
                                          'Save changes',
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 16 * w,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AvatarPreview extends StatelessWidget {
  const _AvatarPreview({required this.controller});

  final EditProfileController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.pickedImage != null) {
      return FutureBuilder(
        future: controller.pickedImage!.readAsBytes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const AppShimmerFill(tone: AppShimmerTone.muted);
          }
          final bytes = snapshot.data;
          if (bytes != null && bytes.isNotEmpty) {
            return Image.memory(
              bytes,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stackTrace) => _placeholder(),
            );
          }
          return _placeholder();
        },
      );
    }
    final url = controller.remoteAvatarUrl;
    if (url != null) {
      return ShimmerNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        tone: AppShimmerTone.muted,
        errorBuilder: (context, error, stackTrace) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return const ColoredBox(
      color: Color(0xFF9E9E9E),
      child: SizedBox.expand(),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.controller,
    required this.widthScale,
    required this.heightScale,
    required this.keyboardType,
    required this.enabled,
    this.maxLength,
    this.errorText,
  });

  final String label;
  final TextEditingController controller;
  final double widthScale;
  final double heightScale;
  final TextInputType keyboardType;
  final bool enabled;
  final int? maxLength;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF474094);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12 * widthScale,
            fontWeight: FontWeight.w600,
            color: primary.withValues(alpha: 0.7),
          ),
        ),
        SizedBox(height: 8 * heightScale),
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          maxLength: maxLength,
          autocorrect: false,
          smartDashesType: SmartDashesType.disabled,
          smartQuotesType: SmartQuotesType.disabled,
          inputFormatters: const [PreventDoubleSpacePeriodFormatter()],
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 16 * widthScale,
            fontWeight: FontWeight.w500,
            color: primary,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.22),
            contentPadding: EdgeInsets.symmetric(
              horizontal: 16 * widthScale,
              vertical: 14 * heightScale,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.55),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.55),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF5A4EE4), width: 1.5),
            ),
          ),
        ),
        if (errorText != null && errorText!.isNotEmpty) ...[
          SizedBox(height: 6 * heightScale),
          Text(
            errorText!,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11 * widthScale,
              fontWeight: FontWeight.w500,
              color: Colors.red,
              height: 1.2,
            ),
          ),
        ],
      ],
    );
  }
}
