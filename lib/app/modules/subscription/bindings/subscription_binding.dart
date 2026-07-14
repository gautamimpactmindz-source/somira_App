import 'package:get/get.dart';

import '../controllers/subscription_controller.dart';
import '../services/google_play_billing_service.dart';

class SubscriptionBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<BillingService>(BillingService.new);
    Get.lazyPut<SubscriptionController>(
      () => SubscriptionController(Get.find<BillingService>()),
    );
  }
}
