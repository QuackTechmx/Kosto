import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gestiona la compra permanente para usar Kosto sin anuncios.
class KostoPremiumService extends ChangeNotifier {
  KostoPremiumService._();

  static final KostoPremiumService instance = KostoPremiumService._();

  static const String removeAdsProductId = 'kosto_remove_ads';
  static const String _premiumPreferenceKey = 'kosto_premium_remove_ads';

  final InAppPurchase _inAppPurchase = InAppPurchase.instance;

  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  ProductDetails? _product;
  bool _initialized = false;
  bool _isPremium = false;
  bool _isAvailable = false;
  bool _isLoading = true;
  bool _isPurchasing = false;
  bool _isRestoring = false;
  String? _errorMessage;

  bool get isPremium => _isPremium;
  bool get isAvailable => _isAvailable;
  bool get isLoading => _isLoading;
  bool get isPurchasing => _isPurchasing;
  bool get isRestoring => _isRestoring;
  ProductDetails? get product => _product;
  String? get errorMessage => _errorMessage;

  /// Carga primero el derecho guardado localmente y comienza a escuchar
  /// las actualizaciones de Google Play / App Store lo antes posible.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final preferences = await SharedPreferences.getInstance();
      _isPremium = preferences.getBool(_premiumPreferenceKey) ?? false;
    } catch (error) {
      debugPrint('Kosto: no se pudo leer el estado Premium: $error');
    }

    _purchaseSubscription = _inAppPurchase.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (Object error) {
        _errorMessage = 'No se pudo consultar el estado de la compra.';
        _isPurchasing = false;
        _isRestoring = false;
        notifyListeners();
        debugPrint('Kosto: error en el flujo de compras: $error');
      },
    );

    notifyListeners();
    unawaited(_loadStoreProduct());
  }

  Future<void> _loadStoreProduct() async {
    try {
      _isAvailable = await _inAppPurchase.isAvailable();

      if (!_isAvailable) {
        _errorMessage = 'La tienda no está disponible en este momento.';
        return;
      }

      final response = await _inAppPurchase.queryProductDetails(
        {removeAdsProductId},
      );

      if (response.error != null) {
        _errorMessage = 'No se pudo consultar el producto en la tienda.';
        debugPrint('Kosto: error consultando producto: ${response.error}');
      }

      if (response.productDetails.isNotEmpty) {
        _product = response.productDetails.first;
        _errorMessage = null;
      } else if (response.notFoundIDs.contains(removeAdsProductId)) {
        _errorMessage =
            'La compra todavía no está configurada en Google Play.';
      }
    } catch (error) {
      _errorMessage = 'No se pudo conectar con la tienda.';
      debugPrint('Kosto: error al cargar el producto Premium: $error');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> buyRemoveAds() async {
    final product = _product;
    if (!_isAvailable || product == null || _isPremium || _isPurchasing) {
      return;
    }

    _errorMessage = null;
    _isPurchasing = true;
    notifyListeners();

    try {
      final started = await _inAppPurchase.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );

      if (!started) {
        _isPurchasing = false;
        _errorMessage = 'Google Play no pudo iniciar la compra.';
        notifyListeners();
      }
    } catch (error) {
      _isPurchasing = false;
      _errorMessage = 'No se pudo iniciar la compra. Inténtalo nuevamente.';
      debugPrint('Kosto: error iniciando compra: $error');
      notifyListeners();
    }
  }

  Future<void> restorePurchases() async {
    if (!_isAvailable || _isRestoring) return;

    _errorMessage = null;
    _isRestoring = true;
    notifyListeners();

    try {
      await _inAppPurchase.restorePurchases();
    } catch (error) {
      _errorMessage = 'No se pudieron restaurar las compras.';
      debugPrint('Kosto: error restaurando compras: $error');
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  Future<void> _handlePurchaseUpdates(
    List<PurchaseDetails> purchases,
  ) async {
    for (final purchase in purchases) {
      if (purchase.productID != removeAdsProductId) continue;

      switch (purchase.status) {
        case PurchaseStatus.pending:
          _isPurchasing = true;
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          // El derecho se conserva localmente y también puede recuperarse
          // solicitando la restauración desde la cuenta de la tienda.
          await _setPremiumEnabled();
          _isPurchasing = false;
          _errorMessage = null;
          break;
        case PurchaseStatus.error:
          _isPurchasing = false;
          _errorMessage = purchase.error?.message ??
              'La compra no pudo completarse.';
          break;
        case PurchaseStatus.canceled:
          _isPurchasing = false;
          break;
      }

      if (purchase.pendingCompletePurchase) {
        try {
          await _inAppPurchase.completePurchase(purchase);
        } catch (error) {
          debugPrint('Kosto: no se pudo finalizar la compra: $error');
          _errorMessage =
              'La compra se recibió, pero no se pudo finalizar correctamente.';
        }
      }
    }

    notifyListeners();
  }

  Future<void> _setPremiumEnabled() async {
    if (_isPremium) return;

    _isPremium = true;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_premiumPreferenceKey, true);
    } catch (error) {
      debugPrint('Kosto: no se pudo guardar el estado Premium: $error');
    }
    notifyListeners();
  }
}
