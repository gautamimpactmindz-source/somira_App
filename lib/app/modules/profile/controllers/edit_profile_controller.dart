import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../shared/auth/auth_storage.dart';
import '../../../shared/validation/input_validators.dart';
import '../../../shared/services/app_feedback.dart';
import '../../../shared/widgets/glass_action_dialog.dart';
import '../services/update_profile_service.dart';
import 'profile_controller.dart';

class EditProfileController extends GetxController {
  late final TextEditingController nameController;
  late final TextEditingController emailController;

  XFile? pickedImage;
  bool saving = false;
  bool _handledUnauthorized = false;
  String? nameError;

  bool get hasAccessToken {
    final token = AuthStorage.instance.accessToken?.trim();
    return token != null && token.isNotEmpty;
  }

  @override
  void onInit() {
    super.onInit();
    nameController = TextEditingController();
    emailController = TextEditingController();
    nameController.addListener(() {
      if (nameError == null) return;
      nameError = null;
      update();
    });
    _syncFromProfile();
  }

  @override
  void onReady() {
    super.onReady();
    if (hasAccessToken || _handledUnauthorized) return;
    _handledUnauthorized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.currentRoute == '/edit-profile') {
        Get.back<void>();
      }
      AppFeedback.showMessage(
        title: 'Profile',
        message: 'Please sign in to edit your profile.',
      );
    });
  }

  Future<void> _syncFromProfile() async {
    final pc = Get.find<ProfileController>();
    if (pc.user == null && pc.isLoggedIn) {
      await pc.refreshUser();
    }
    final u = pc.user;
    if (u != null) {
      nameController.text = u.name;
      emailController.text = u.email;
    }
    update();
  }

  Future<void> openImageSourceSheet() async {
    if (saving) return;
    final navContext = Get.overlayContext ?? Get.context;
    if (navContext == null) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: navContext,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      isScrollControlled: true,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.paddingOf(sheetContext).bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + bottomInset),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22000000),
                  blurRadius: 16,
                  offset: Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                Text(
                  'Update profile photo',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade900,
                  ),
                ),
                const SizedBox(height: 4),
                ListTile(
                  leading: Icon(
                    Icons.photo_library_outlined,
                    color: Colors.grey.shade800,
                  ),
                  title: const Text('Choose from gallery'),
                  onTap: () =>
                      Navigator.pop(sheetContext, ImageSource.gallery),
                ),
                ListTile(
                  leading: Icon(
                    Icons.photo_camera_outlined,
                    color: Colors.grey.shade800,
                  ),
                  title: const Text('Take a photo'),
                  onTap: () =>
                      Navigator.pop(sheetContext, ImageSource.camera),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );

    if (source != null) {
      await pickProfileImage(source);
    }
  }

  Future<void> pickProfileImage(ImageSource source) async {
  try {
    final picker = ImagePicker();

    final XFile? file = await picker.pickImage(
      source: source,
      maxWidth: 1536,
      imageQuality: 88,
    );

    if (file == null) return;

    pickedImage = file;
    update();

  } on PlatformException catch (e) {
    AppFeedback.showMessage(
      title: 'Photos',
      message: e.message ?? 'Could not open photo picker',
    );
  }
}

  Future<void> save() async {
    if (saving) return;
    final name = InputValidators.sanitizeName(nameController.text);
    final profileEmail = Get.find<ProfileController>().user?.email.trim() ?? '';
    nameError = InputValidators.nameError(
      nameController.text,
      maxLength: InputValidators.editProfileNameMaxLength,
    );
    if (nameError != null) {
      update();
      return;
    }
    if (profileEmail.isEmpty || !InputValidators.isValidEmail(profileEmail)) {
      AppFeedback.showMessage(
        title: 'Profile',
        message: 'Could not read account email.',
      );
      return;
    }

    saving = true;
    update();
    try {
      await UpdateProfileService.instance.updateProfile(
        name: name,
        email: profileEmail,
        imageFile: pickedImage,
      );
      pickedImage = null;
      await Get.find<ProfileController>().refreshUser(forceRefresh: true);
      final u = Get.find<ProfileController>().user;
      if (u != null) {
        nameController.text = u.name;
        emailController.text = u.email;
      }
      GlassActionDialog.show(
        title: 'Profile',
        message: 'Your profile is updated successfully.',
        primaryText: 'OK',
        onPrimaryTap: () {
          Get.back<void>();
          Get.back<void>();
        },
      );
    } catch (e) {
      AppFeedback.showMessage(
        title: 'Profile',
        message: e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      saving = false;
      update();
    }
  }

  String? get remoteAvatarUrl {
    final u = Get.find<ProfileController>().user;
    final url = u?.profileImageUrl?.trim();
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    return null;
  }

  /// Clears edits, validation errors, and unsaved photo when leaving the screen.
  void resetFormState() {
    nameError = null;
    pickedImage = null;
    saving = false;
    if (Get.isRegistered<ProfileController>()) {
      final u = Get.find<ProfileController>().user;
      if (u != null) {
        nameController.text = u.name;
        emailController.text = u.email;
      } else {
        nameController.clear();
        emailController.clear();
      }
    } else {
      nameController.clear();
      emailController.clear();
    }
    FocusManager.instance.primaryFocus?.unfocus();
    update();
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    super.onClose();
  }
}
