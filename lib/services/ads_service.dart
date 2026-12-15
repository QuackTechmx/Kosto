import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'premium_service.dart';

/// Centraliza el consentimiento, la carga y la presentación de anuncios.
/// Durante el desarrollo se usan exclusivamente IDs oficiales de prueba.
class KostoAdsService {
  KostoAdsService._();

  static const bool useTestAdUnitIds = true;
  static const Duration interstitialCooldown = Duration(minutes: 3);
  static const String _lastInterstitialKey =
      'kosto_last_interstitial_shown_at_ms';

  static const String _androidBannerTestId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _iosBannerTestId =
      'ca-app-pub-3940256099942544/2934735716';
  static const String _androidInterstitialTestId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _iosInterstitialTestId =
      'ca-app-pub-3940256099942544/4411468910';

  static Future<void>? _initialization;
  static bool _canRequestAds = false;
  static bool _mobileAdsInitialized = false;
  static bool _interstitialLoading = false;
  static bool _interstitialShowing = false;
  static InterstitialAd? _interstitialAd;
  static Completer<void>? _activeInterstitial;

  static bool get canRequestAds => _canRequestAds;

  static Future<void> initialize() {
    return _initialization ??= _initialize();
  }

  static Future<void> _initialize() async {
    KostoPremiumService.instance.addListener(_handlePremiumChanged);
    if (KostoPremiumService.instance.isPremium) return;

    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    final consentFinished = Completer<void>();

    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
            () {
          ConsentForm.loadAndShowConsentFormIfRequired((formError) async {
            if (formError != null) {
              debugPrint(
                'Kosto: no se pudo mostrar el formulario de consentimiento: '
                    '${formError.message}',
              );
            }
            await _initializeMobileAdsIfAllowed();
            if (!consentFinished.isCompleted) consentFinished.complete();
          });
        },
            (FormError error) async {
          debugPrint('Kosto: error actualizando consentimiento: ${error.message}');
          // UMP puede conservar un consentimiento válido de una sesión previa.
          await _initializeMobileAdsIfAllowed();
          if (!consentFinished.isCompleted) consentFinished.complete();
        },
      );

      // Evita bloquear el arranque si el servicio de consentimiento no responde.
      await consentFinished.future.timeout(const Duration(seconds: 25));
    } on TimeoutException {
      debugPrint('Kosto: tiempo de espera agotado al consultar consentimiento.');
    } catch (error) {
      debugPrint('Kosto: no se pudo inicializar publicidad: $error');
    }
  }

  static Future<void> _initializeMobileAdsIfAllowed() async {
    if (KostoPremiumService.instance.isPremium) return;
    try {
      _canRequestAds = await ConsentInformation.instance.canRequestAds();
      if (!_canRequestAds || _mobileAdsInitialized) return;

      await MobileAds.instance.initialize();
      _mobileAdsInitialized = true;
      _loadInterstitial();
    } catch (error) {
      _canRequestAds = false;
      debugPrint('Kosto: Mobile Ads no pudo inicializarse: $error');
    }
  }

  static String get bannerAdUnitId {
    if (KostoPremiumService.instance.isPremium || !useTestAdUnitIds) return '';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return _androidBannerTestId;
      case TargetPlatform.iOS:
        return _iosBannerTestId;
      default:
        return '';
    }
  }

  static String get interstitialAdUnitId {
    if (KostoPremiumService.instance.isPremium || !useTestAdUnitIds) return '';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return _androidInterstitialTestId;
      case TargetPlatform.iOS:
        return _iosInterstitialTestId;
      default:
        return '';
    }
  }

  static void _loadInterstitial() {
    if (KostoPremiumService.instance.isPremium || !_canRequestAds ||
        !_mobileAdsInitialized ||
        _interstitialLoading ||
        _interstitialAd != null ||
        interstitialAdUnitId.isEmpty) {
      return;
    }

    _interstitialLoading = true;
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialLoading = false;
          if (KostoPremiumService.instance.isPremium) {
            ad.dispose();
            return;
          }
          _interstitialAd = ad;
          debugPrint('Kosto: intersticial preparado.');
        },
        onAdFailedToLoad: (error) {
          _interstitialLoading = false;
          debugPrint('Kosto: no se pudo cargar intersticial: $error');
        },
      ),
    );
  }

  /// Muestra un intersticial solo si hay uno listo y pasaron 3 minutos.
  /// Si no está disponible, retorna inmediatamente para no bloquear el PDF.
  static Future<void> showInterstitialBeforePdf() async {
    if (KostoPremiumService.instance.isPremium || !_canRequestAds || !_mobileAdsInitialized) return;

    // Si otro PDF ya está mostrando un anuncio, espera a que termine.
    final active = _activeInterstitial;
    if (active != null) {
      await active.future;
      return;
    }

    if (await _isInsideCooldown()) return;

    final ad = _interstitialAd;
    if (ad == null || _interstitialShowing) {
      _loadInterstitial();
      return;
    }

    _interstitialAd = null;
    _interstitialShowing = true;
    final completed = Completer<void>();
    _activeInterstitial = completed;

    void finish(InterstitialAd closedAd) {
      closedAd.dispose();
      _interstitialShowing = false;
      _activeInterstitial = null;
      if (!completed.isCompleted) completed.complete();
      _loadInterstitial();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (shownAd) {
        unawaited(_saveInterstitialShownAt());
      },
      onAdDismissedFullScreenContent: finish,
      onAdFailedToShowFullScreenContent: (failedAd, error) {
        debugPrint('Kosto: no se pudo mostrar el intersticial: $error');
        finish(failedAd);
      },
    );

    try {
      await ad.show();
      await completed.future;
    } catch (error) {
      debugPrint('Kosto: error al abrir el intersticial: $error');
      ad.dispose();
      _interstitialShowing = false;
      _activeInterstitial = null;
      if (!completed.isCompleted) completed.complete();
      _loadInterstitial();
    }
  }

  static Future<bool> _isInsideCooldown() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final lastShown = preferences.getInt(_lastInterstitialKey);
      if (lastShown == null) return false;

      final elapsed = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(lastShown),
      );
      return elapsed < interstitialCooldown;
    } catch (error) {
      // Si no se puede leer la preferencia, se prioriza no bloquear al usuario.
      debugPrint('Kosto: no se pudo consultar el intervalo publicitario: $error');
      return true;
    }
  }

  static Future<void> _saveInterstitialShownAt() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt(
        _lastInterstitialKey,
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (error) {
      debugPrint('Kosto: no se pudo guardar el intervalo publicitario: $error');
    }
  }

  static void _handlePremiumChanged() {
    if (KostoPremiumService.instance.isPremium) {
      _interstitialAd?.dispose();
      _interstitialAd = null;
      _interstitialLoading = false;
    } else if (_canRequestAds && _mobileAdsInitialized) {
      _loadInterstitial();
    }
  }

  static Future<bool> isPrivacyOptionsRequired() async {
    if (KostoPremiumService.instance.isPremium) return false;
    return await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
  }

  static Future<void> showPrivacyOptions() async {
    if (KostoPremiumService.instance.isPremium) return;
    final completed = Completer<void>();
    ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) {
        debugPrint('Kosto: error en opciones de privacidad: ${error.message}');
      }
      if (!completed.isCompleted) completed.complete();
    });
    await completed.future;
    _canRequestAds = await ConsentInformation.instance.canRequestAds();
  }
}
