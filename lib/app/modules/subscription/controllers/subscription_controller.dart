import 'package:get/get.dart';

import '../services/google_play_billing_service.dart';

enum SubscriptionPlanType { annual, monthly }

class SubscriptionController extends GetxController {
  SubscriptionController(this.billingService);

  final BillingService billingService;
  final selectedPlan = SubscriptionPlanType.annual.obs;

  @override
  void onInit() {
    super.onInit();
    billingService.initialize();
  }

  void selectPlan(SubscriptionPlanType plan) {
    selectedPlan.value = plan;
  }

  Future<void> startSubscriptionPurchase() async {
    if (selectedPlan.value == SubscriptionPlanType.annual) {
      await billingService.buyYearlyPlan();
      return;
    }
    await billingService.buyMonthlyPlan();
  }

  Future<void> restoreSubscription() => billingService.restorePurchases();

  bool get canStartSelectedPurchase {
    if (billingService.isPurchasing.value ||
        billingService.isLoading.value ||
        !billingService.isStoreAvailable.value) {
      return false;
    }
    if (selectedPlan.value == SubscriptionPlanType.annual) {
      return billingService.yearlyPlan.value != null;
    }
    return billingService.monthlyPlan.value != null;
  }
}
