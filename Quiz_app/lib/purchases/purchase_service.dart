import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

import '../core/quiz_api.dart';
import 'purchase_products.dart';

class PurchaseService extends ChangeNotifier {
  PurchaseService._();
  static final PurchaseService instance = PurchaseService._();

  final InAppPurchase _store = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  final Map<String, ProductDetails> _products = {};
  bool _available = false;
  bool _busy = false;
  bool _initialized = false;
  String? _message;
  bool? _premium;

  bool get available => _available;
  bool get initialized => _initialized;
  bool get busy => _busy;
  String? get message => _message;
  bool? get isPremium => _premium;
  List<ProductDetails> get products => _products.values.toList();

  Future<void> initialize() async {
    _subscription ??= _store.purchaseStream.listen(
      _onPurchases,
      onError: (Object error) {
        debugPrint('Play purchase stream error: $error');
        _setMessage('Google Play billing had a problem. Please try again.');
      },
    );
    try {
      _available = await _store.isAvailable();
      debugPrint('Google Play billing available: $_available');
      if (_available) await loadProducts();
    } catch (error) {
      debugPrint('Google Play billing initialization failed: $error');
      _available = false;
      _setMessage('Google Play billing is unavailable on this device.');
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> loadProducts() async {
    if (!_available) return;
    try {
      final response = await _store.queryProductDetails(PurchaseProducts.all);
      for (final product in response.productDetails) {
        _products[product.id] = product;
      }
      if (response.notFoundIDs.isNotEmpty) debugPrint('Play products not found: ${response.notFoundIDs}');
      if (response.error != null) {
        debugPrint('Play product query error: ${response.error}');
        _setMessage('Could not load premium prices. Please retry.');
      }
    } catch (error) {
      debugPrint('Play product query failed: $error');
      _setMessage('Could not load premium prices. Please retry.');
    }
    notifyListeners();
  }

  Future<void> buy(ProductDetails product) async {
    if (!_available || _busy) return;
    _setBusy(true);
    _setMessage(null);
    try {
      PurchaseParam param = PurchaseParam(productDetails: product);
      if (defaultTargetPlatform == TargetPlatform.android && PurchaseProducts.subscriptionIds.contains(product.id)) {
        final offerToken = product is GooglePlayProductDetails ? product.offerToken : null;
        if (offerToken == null) {
          _setMessage('No subscription offer is available for this product.');
          _setBusy(false);
          return;
        }
        param = GooglePlayPurchaseParam(productDetails: product, offerToken: offerToken);
      }
      await _store.buyNonConsumable(purchaseParam: param);
      debugPrint('Started Play purchase: ${product.id}');
    } catch (error) {
      debugPrint('Could not start Play purchase: $error');
      _setMessage('Could not start the purchase. Check Play Store and try again.');
      _setBusy(false);
    }
  }

  Future<void> restore() async {
    if (!_available) {
      _setMessage('Google Play billing is unavailable on this device.');
      return;
    }
    _setBusy(true);
    _setMessage(null);
    try {
      await _store.restorePurchases();
      debugPrint('Requested Play purchase restore.');
      await refreshPremiumStatus();
      _setBusy(false);
    } catch (error) {
      debugPrint('Play restore failed: $error');
      _setMessage('Could not restore purchases. Please try again.');
      _setBusy(false);
    }
  }

  Future<void> refreshPremiumStatus() async {
    try {
      final status = await QuizApi.get('/api/premium/status') as Map;
      _premium = status['isPremium'] == true;
      notifyListeners();
    } catch (error) {
      debugPrint('Premium status refresh failed: $error');
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      debugPrint('Play purchase update: ${purchase.productID} ${purchase.status}');
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _setBusy(true);
          _setMessage('Purchase pending in Google Play.');
          break;
        case PurchaseStatus.error:
          _setMessage(purchase.error?.message ?? 'Purchase failed. Please try again.');
          _setBusy(false);
          break;
        case PurchaseStatus.canceled:
          _setMessage('Purchase canceled.');
          _setBusy(false);
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final token = purchase.verificationData.serverVerificationData;
          if (token.isEmpty) {
            _setMessage('Google Play did not provide a purchase token. Restore and try again.');
            _setBusy(false);
            break;
          }
          try {
            final result = await QuizApi.post('/api/premium/verify', {'productId': purchase.productID, 'purchaseToken': token});
            _premium = result['isPremium'] == true;
            _setMessage(_premium == true ? 'Premium is active on your account.' : 'Purchase verified.');
            if (purchase.pendingCompletePurchase) await _store.completePurchase(purchase);
            _setBusy(false);
            notifyListeners();
          } catch (error) {
            debugPrint('Server did not verify purchase: $error');
            _setMessage(QuizApi.userMessage(error));
            _setBusy(false);
          }
          break;
      }
    }
    if (purchases.isEmpty) debugPrint('Google Play returned an empty purchase update.');
  }

  void clearMessage() => _setMessage(null);
  void _setBusy(bool value) { _busy = value; notifyListeners(); }
  void _setMessage(String? value) { _message = value; notifyListeners(); }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
