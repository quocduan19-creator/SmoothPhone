import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import 'billing_gateway.dart';

/// Cài đặt thật bằng plugin in_app_purchase: Google Play Billing (Android), StoreKit (iOS).
/// Đây là file DUY NHẤT phụ thuộc API của plugin.
class InAppPurchaseGateway implements BillingGateway {
  InAppPurchaseGateway([InAppPurchase? iap]) : _iap = iap ?? InAppPurchase.instance;

  final InAppPurchase _iap;
  final Map<String, ProductDetails> _details = {};

  @override
  String get platform => switch (defaultTargetPlatform) {
        TargetPlatform.android => 'android',
        TargetPlatform.iOS => 'ios',
        _ => 'other',
      };

  @override
  Stream<List<StorePurchase>> get purchases =>
      _iap.purchaseStream.map((list) => list.map(_map).toList());

  @override
  Future<bool> isAvailable() async {
    try {
      return await _iap.isAvailable();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<StoreProductsResult> queryProducts(Set<String> ids) async {
    try {
      final response = await _iap.queryProductDetails(ids);
      for (final d in response.productDetails) {
        _details[d.id] = d;
      }
      return StoreProductsResult(
        products: [
          for (final d in response.productDetails)
            StoreProduct(
              id: d.id,
              title: d.title,
              description: d.description,
              price: d.price,
              rawPrice: d.rawPrice,
              currencyCode: d.currencyCode,
            ),
        ],
        notFoundIds: List<String>.from(response.notFoundIDs),
        error: response.error?.message,
      );
    } catch (e) {
      return StoreProductsResult(
        products: const [],
        notFoundIds: ids.toList(),
        error: '$e',
      );
    }
  }

  @override
  Future<bool> buy(String productId) async {
    final details = _details[productId];
    if (details == null) return false;
    // Với in_app_purchase, cả thuê bao lẫn sản phẩm mua một lần (non-consumable) đều dùng buyNonConsumable.
    return _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: details),
    );
  }

  @override
  Future<void> restore() => _iap.restorePurchases();

  @override
  Future<void> complete(StorePurchase purchase) async {
    final raw = purchase.raw;
    if (raw is PurchaseDetails) {
      await _iap.completePurchase(raw);
    }
  }

  StorePurchase _map(PurchaseDetails d) {
    bool? autoRenewing;
    if (d is GooglePlayPurchaseDetails) {
      autoRenewing = d.billingClientPurchase.isAutoRenewing;
    }

    DateTime? when;
    final millis = int.tryParse(d.transactionDate ?? '');
    if (millis != null) {
      when = DateTime.fromMillisecondsSinceEpoch(millis);
    }

    final status = switch (d.status) {
      PurchaseStatus.pending => StorePurchaseStatus.pending,
      PurchaseStatus.purchased => StorePurchaseStatus.purchased,
      PurchaseStatus.restored => StorePurchaseStatus.restored,
      PurchaseStatus.error => StorePurchaseStatus.error,
      PurchaseStatus.canceled => StorePurchaseStatus.canceled,
    };

    return StorePurchase(
      productId: d.productID,
      status: status,
      purchaseId: d.purchaseID,
      transactionDate: when,
      serverVerificationData: d.verificationData.serverVerificationData,
      localVerificationData: d.verificationData.localVerificationData,
      verificationSource: d.verificationData.source,
      androidAutoRenewing: autoRenewing,
      errorMessage: d.error?.message,
      needsCompletion: d.pendingCompletePurchase,
      raw: d,
    );
  }
}
