import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import '../../../shared/auth/auth_storage.dart';
import '../../../shared/config/api_config.dart';
import '../../profile/services/user_me_service.dart';

class BillingService extends GetxService {
  static const String monthlyProductId =
    'com.somira.premium.monthly';

static const String yearlyProductId =
    'com.somira.premium.yearly';

static const Set<String> _productIds = {
  monthlyProductId,
  yearlyProductId,
};
  static const String _activeSubscriptionKey = 'active_subscription';
  static const String _lastProcessedTokenKey = 'last_processed_purchase_token';
  static const String _subscriptionPostUrl =
      '${ApiConfig.apiBaseUrl}/user/subscription';

  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  final GetStorage _box = GetStorage();
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;

  final isStoreAvailable = false.obs;
  final isLoading = false.obs;
  final isPurchasing = false.obs;
  final isRestoring = false.obs;
  final monthlyPlan = Rxn<ProductDetails>();
  final yearlyPlan = Rxn<ProductDetails>();
  final formattedYearlySavings = RxnString();
  final hasActiveSubscription = false.obs;
  final statusMessage = ''.obs;
  bool _initialized = false;

  bool get _isIOS =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

bool get _isAndroid =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

bool get _isSupportedPlatform => _isAndroid || _isIOS;

  bool get canStartPurchase =>
      _isSupportedPlatform &&
      isStoreAvailable.value &&
      monthlyPlan.value != null &&
      !isPurchasing.value &&
      !isLoading.value;

  void _refreshFormattedYearlySavings() {
    final monthly = monthlyPlan.value;
    final yearly = yearlyPlan.value;
    if (monthly == null || yearly == null) {
      formattedYearlySavings.value = null;
      return;
    }

    final monthlyAmount = _effectiveRawPrice(monthly);
    final yearlyAmount = _effectiveRawPrice(yearly);
    if (monthlyAmount <= 0 || yearlyAmount <= 0) {
      formattedYearlySavings.value = null;
      return;
    }

    final savings = (monthlyAmount * 12) - yearlyAmount;
    if (savings <= 0.001) {
      formattedYearlySavings.value = null;
      return;
    }

    formattedYearlySavings.value =
        _formatLikeProductPrice(savings, monthly);
  }

  static double effectiveRawPrice(ProductDetails product) =>
      _effectiveRawPrice(product);

  static double _effectiveRawPrice(ProductDetails product) {
    if (product.rawPrice > 0) return product.rawPrice;
    return _parseLocalizedPriceAmount(product.price) ?? 0;
  }

  static double? _parseLocalizedPriceAmount(String price) {
    final match = RegExp(r'[\d][\d.,]*').firstMatch(price.trim());
    if (match == null) return null;

    var sample = match.group(0)!;
    final separator = _decimalSeparator(sample);
    if (separator == ',') {
      final lastComma = sample.lastIndexOf(',');
      final lastDot = sample.lastIndexOf('.');
      if (lastComma > lastDot) {
        sample = sample.replaceAll('.', '').replaceAll(',', '.');
      } else {
        sample = sample.replaceAll(',', '');
      }
    } else {
      sample = sample.replaceAll(',', '');
    }
    return double.tryParse(sample);
  }

  static String _formatLikeProductPrice(
    double amount,
    ProductDetails reference,
  ) {
    final price = reference.price.trim();
    final match = RegExp(r'[\d][\d.,]*').firstMatch(price);
    if (match == null) {
      return _formatWithCurrencyCode(amount, reference.currencyCode);
    }

    final sample = match.group(0)!;
    final separator = _decimalSeparator(sample);
    final fractionDigits = _fractionDigits(sample, separator);

    var numeric = amount.toStringAsFixed(fractionDigits);
    if (separator == ',') {
      final parts = numeric.split('.');
      numeric = '${parts[0]},${parts.length > 1 ? parts[1] : '00'}';
    }

    final prefix = price.substring(0, match.start);
    final suffix = price.substring(match.end);
    if (prefix.isEmpty && suffix.isEmpty) {
      return _formatWithCurrencyCode(amount, reference.currencyCode);
    }
    return '$prefix$numeric$suffix';
  }

  static String _formatWithCurrencyCode(double amount, String currencyCode) {
    final code = currencyCode.trim().toUpperCase();
    final formatted = amount.toStringAsFixed(2);
    return switch (code) {
      'USD' => '\$$formatted',
      'INR' => '₹$formatted',
      'EUR' => '€$formatted',
      'GBP' => '£$formatted',
      'AUD' => 'A\$$formatted',
      'CAD' => 'CA\$$formatted',
      _ => '$code $formatted',
    };
  }

  static String _decimalSeparator(String sample) {
    final lastComma = sample.lastIndexOf(',');
    final lastDot = sample.lastIndexOf('.');
    if (lastComma == -1 && lastDot == -1) return '.';
    if (lastComma > lastDot) return ',';
    return '.';
  }

  static int _fractionDigits(String sample, String separator) {
    final index = sample.lastIndexOf(separator);
    if (index == -1) return 0;
    return sample.length - index - 1;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    isLoading.value = true;
    try {
      hasActiveSubscription.value =
          AuthStorage.instance.isSubscribed ||
          _box.read(_activeSubscriptionKey) == true;
      if (!_isSupportedPlatform) {
  statusMessage.value = 'In-app purchases are unsupported on this platform.';
  isStoreAvailable.value = false;
  return;
}

      _purchaseSubscription ??= _inAppPurchase.purchaseStream.listen(
        _handlePurchaseUpdates,
        onDone: () {
  _purchaseSubscription = null;
},
        onError: (Object _) {
          isPurchasing.value = false;
          isRestoring.value = false;
          statusMessage.value = 'Could not listen to purchase updates.';
        },
      );

      isStoreAvailable.value = await _inAppPurchase.isAvailable();
      if (!isStoreAvailable.value) {
        statusMessage.value = throw Exception(
  _isIOS
      ? 'Missing App Store receipt.'
      : 'Missing Google Play purchase token.',
);
        return;
      }

      final response = await _inAppPurchase.queryProductDetails(_productIds);
      if (response.error != null) {
        statusMessage.value = response.error!.message;
      }
      if (response.productDetails.isNotEmpty) {
  for (final product in response.productDetails) {
    if (product.id == monthlyProductId) {
      monthlyPlan.value = product;
    }

    if (product.id == yearlyProductId) {
      yearlyPlan.value = product;
    }
  }

  _refreshFormattedYearlySavings();

  if (monthlyPlan.value == null &&
      yearlyPlan.value == null) {
    statusMessage.value =
        'Subscription items not found.';
  }
}

      // await restorePurchases();
      // if (!hasActiveSubscription.value && statusMessage.value.isEmpty) {
      //   statusMessage.value = 'No active subscription found.';
      // }
    } catch (e, stackTrace) {
      debugPrint('[Billing] initialize failed: $e');
      debugPrintStack(stackTrace: stackTrace);
      final readable = switch (e) {
        MissingPluginException _ =>
          'Billing plugin not available in this build. Reinstall app and retry.',
        PlatformException p =>
          (p.message ?? '').trim().isNotEmpty
              ? p.message!.trim()
              : '${_isIOS ? 'App Store' : 'Google Play'} billing error (${p.code}).',
        _ => e.toString().replaceFirst('Exception: ', ''),
      };
      statusMessage.value = readable.isEmpty
          ? 'Failed to initialize Billing.'
          : readable;
      _initialized = false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> buyMonthlyPlan() async {
  final product = monthlyPlan.value;
  if (product == null) return;

  await buyPlan(product);
}

Future<void> buyYearlyPlan() async {
  final product = yearlyPlan.value;
  if (product == null) return;

  await buyPlan(product);
}

  Future<void> buyPlan(ProductDetails product) async {
    if (isPurchasing.value || !isStoreAvailable.value) {
  return;
}

isPurchasing.value = true;
statusMessage.value = '';

final param = PurchaseParam(productDetails: product);

try {
  final started = await _inAppPurchase.buyNonConsumable(
    purchaseParam: param,
  );

  if (!started) {
    isPurchasing.value = false;
    statusMessage.value =
        'Purchase flow could not be started.';
  }
} catch (_) {
  isPurchasing.value = false;
  statusMessage.value =
      'Purchase flow failed to start.';
}
  }

  Future<void> restorePurchases() async {
    if (!_isSupportedPlatform ||
    !isStoreAvailable.value ||
    isRestoring.value) {
  return;
}
    isRestoring.value = true;
    statusMessage.value = 'Checking purchases...';
    try {
      await _inAppPurchase.restorePurchases();
    } catch (_) {
      statusMessage.value = 'Could not restore purchases.';
    } finally {
      isRestoring.value = false;
      if (!hasActiveSubscription.value &&
          statusMessage.value == 'Checking purchases...') {
        statusMessage.value = 'No active subscription found.';
      }
    }
  }

  void _handlePurchaseUpdates(List<PurchaseDetails> purchases) {
    if (purchases.isEmpty) {
      return;
    }

    for (final purchase in purchases) {
      unawaited(_processPurchase(purchase));
    }
  }

  Future<void> _processPurchase(PurchaseDetails purchase) async {
    if (!_productIds.contains(purchase.productID)) {
      return;
    }
    switch (purchase.status) {
      case PurchaseStatus.pending:
        isPurchasing.value = true;
        statusMessage.value = 'Purchase pending...';
        break;
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        try {
          await _postSubscriptionToBackend(purchase);
          await _setSubscriptionActive(true);
          isPurchasing.value = false;
          isRestoring.value = false;
          statusMessage.value = 'Subscription activated.';
        } catch (e) {
          isPurchasing.value = false;
          isRestoring.value = false;
          statusMessage.value = e.toString().replaceFirst('Exception: ', '');
        }
        break;
      case PurchaseStatus.error:
        isPurchasing.value = false;
        isRestoring.value = false;
        statusMessage.value = purchase.error?.message ?? 'Purchase failed.';
        break;
      case PurchaseStatus.canceled:
        isPurchasing.value = false;
        isRestoring.value = false;
        statusMessage.value = 'Purchase canceled.';
        break;
    }
    if (purchase.pendingCompletePurchase) {
      await _inAppPurchase.completePurchase(purchase);
    }
  }

  Future<void> _postSubscriptionToBackend(PurchaseDetails purchase) async {
    final token = AuthStorage.instance.accessToken?.trim();
    if (token == null || token.isEmpty) {
      throw Exception('Please sign in to activate subscription.');
    }
    final user = await UserMeService.instance.fetchMe();
    final purchaseId = (purchase.purchaseID ?? '').trim();
    final purchaseToken = purchase.verificationData.serverVerificationData.trim();
    if (purchaseToken.isEmpty) {
      throw Exception(
  _isIOS
      ? 'Missing App Store receipt.'
      : 'Missing Google Play purchase token.',
);
    }
    if (_box.read(_lastProcessedTokenKey) == purchaseToken &&
        hasActiveSubscription.value) {
      return;
    }
    final body = jsonEncode({
      'userId': user.id,
      'productId': purchase.productID,
      'purchaseToken': purchaseToken,
      'purchaseId': purchaseId,
      'orderId': purchaseId,
    });

    final response = await http.post(
      Uri.parse(_subscriptionPostUrl),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: body,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Subscription activation failed (${response.statusCode}).');
    }
    if (response.body.trim().isEmpty) {
      return;
    }
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic> && decoded['status'] == false) {
      final msg =
          decoded['message']?.toString() ?? 'Subscription activation failed.';
      throw Exception(msg);
    }
    await _box.write(_lastProcessedTokenKey, purchaseToken);
  }

  Future<void> _setSubscriptionActive(bool isActive) async {
    hasActiveSubscription.value = isActive;
    await _box.write(_activeSubscriptionKey, isActive);
    await AuthStorage.instance.setIsSubscribed(isActive);
  }

  @override
  void onClose() {
    _purchaseSubscription?.cancel();
    super.onClose();
  }
}
