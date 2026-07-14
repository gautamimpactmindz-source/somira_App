import 'package:get/get.dart';

import '../controllers/morning_full_controller.dart';

class MorningFullBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MorningFullController>(
      MorningFullController.new,
      fenix: true,
    );
  }
}
