import 'package:get/get.dart';

import '../controllers/calm_controller.dart';

class CalmBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CalmController>(
      () => CalmController(),
    );
  }
}