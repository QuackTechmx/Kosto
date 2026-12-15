import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ads_service.dart';
import '../services/premium_service.dart';

/// Banner estándar compartido por las pantallas de Kosto.
/// Mantiene un espacio fijo para que el anuncio no altere el diseño.
class KostoBannerAd extends StatefulWidget {
  const KostoBannerAd({super.key});

  @override
  State<KostoBannerAd> createState() => _KostoBannerAdState();
}

class _KostoBannerAdState extends State<KostoBannerAd> {
  BannerAd? _bannerAd;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    KostoPremiumService.instance.addListener(_handlePremiumChanged);
    unawaited(_initializeAndLoad());
  }

  void _handlePremiumChanged() {
    if (!mounted) return;

    if (KostoPremiumService.instance.isPremium) {
      _bannerAd?.dispose();
      _loading = false;
      setState(() => _bannerAd = null);
    } else {
      unawaited(_initializeAndLoad());
    }
  }

  Future<void> _initializeAndLoad() async {
    await KostoAdsService.initialize();

    if (!mounted ||
        KostoPremiumService.instance.isPremium ||
        !KostoAdsService.canRequestAds) return;

    await _loadBanner();
  }

  Future<void> _loadBanner() async {
    if (_loading || _bannerAd != null) return;

    final adUnitId = KostoAdsService.bannerAdUnitId;
    if (adUnitId.isEmpty) return;

    _loading = true;

    // Banner estándar de 320 x 50 dp.
    const size = AdSize.banner;

    final ad = BannerAd(
      adUnitId: adUnitId,
      request: const AdRequest(),
      size: size,
      listener: BannerAdListener(
        onAdLoaded: (loadedAd) {
          if (!mounted || KostoPremiumService.instance.isPremium) {
            loadedAd.dispose();
            _loading = false;
            return;
          }

          setState(() {
            _bannerAd = loadedAd as BannerAd;
            _loading = false;
          });
        },
        onAdFailedToLoad: (failedAd, error) {
          failedAd.dispose();
          _loading = false;

          debugPrint('Kosto: no se pudo cargar el banner: $error');

          if (mounted) setState(() {});
        },
      ),
    );

    try {
      await ad.load();
    } catch (error) {
      ad.dispose();
      _loading = false;
      debugPrint('Kosto: error al solicitar el banner: $error');

      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (KostoPremiumService.instance.isPremium) {
      return const SizedBox.shrink();
    }

    final ad = _bannerAd;

    if (ad == null) {
      return const SizedBox.shrink();
    }

    final width = ad.size.width.toDouble();
    final height = ad.size.height.toDouble();

    return SafeArea(
      top: false,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: ColoredBox(
          color: Colors.white,
          child: Center(
            child: SizedBox(
              width: width,
              height: height,
              child: AdWidget(ad: ad),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    KostoPremiumService.instance.removeListener(_handlePremiumChanged);
    _bannerAd?.dispose();
    super.dispose();
  }
}

/// Punto de entrada visible solo cuando UMP exige que el usuario
/// pueda volver a abrir sus opciones de privacidad.
class KostoPrivacyOptionsEntryPoint extends StatefulWidget {
  const KostoPrivacyOptionsEntryPoint({super.key});

  @override
  State<KostoPrivacyOptionsEntryPoint> createState() =>
      _KostoPrivacyOptionsEntryPointState();
}

class _KostoPrivacyOptionsEntryPointState
    extends State<KostoPrivacyOptionsEntryPoint> {
  late Future<bool> _requiredFuture;

  @override
  void initState() {
    super.initState();
    _requiredFuture = _checkRequirement();
  }

  Future<bool> _checkRequirement() async {
    await KostoAdsService.initialize();
    return KostoAdsService.isPrivacyOptionsRequired();
  }

  Future<void> _openPrivacyOptions() async {
    await KostoAdsService.showPrivacyOptions();

    if (!mounted) return;

    setState(() {
      _requiredFuture = _checkRequirement();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _requiredFuture,
      builder: (context, snapshot) {
        if (snapshot.data != true) {
          return const SizedBox.shrink();
        }

        return IconButton(
          tooltip: 'Opciones de privacidad',
          onPressed: _openPrivacyOptions,
          icon: const Icon(Icons.privacy_tip_outlined),
        );
      },
    );
  }
}
