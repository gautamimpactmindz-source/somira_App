import 'package:get/get.dart';

import '../controllers/sleep_sound_selection_controller.dart';
import '../views/sleep_sound_selection_view.dart';
import '../views/sleep_space_selection_view.dart';

class SleepBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SleepSoundSelectionController>(
      SleepSoundSelectionController.new,
      fenix: true,
    );
    Get.lazyPut<SleepSpaceSelectionController>(
      SleepSpaceSelectionController.new,
      fenix: true,
    );
  }
}
