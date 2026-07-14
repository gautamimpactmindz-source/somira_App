import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../modules/profile/controllers/profile_controller.dart';

/// Rebuilds when [ProfileController] updates (e.g. after `/me` loads) so greetings
/// can show the user's name as soon as it is available.
class ProfileReactiveScope extends StatelessWidget {
  const ProfileReactiveScope({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<ProfileController>()) {
      return builder(context);
    }
    return GetBuilder<ProfileController>(
      builder: (_) => builder(context),
    );
  }
}
