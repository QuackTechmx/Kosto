import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ads_service.dart';

/// Banner adaptativo compartido por Inicio, Productos e Insumos.
/// Si no hay consentimiento o el anuncio falla, no reserva espacio vacío.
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
    unawaited(_initializeAndLoad());
  }

  Future<void> _initializeAndLoad() async {
    await KostoAdsService.initialize();
    if (!mounted || !KostoAdsService.canRequestAds) return;
    await _loadBanner();
  }

  Future<void> _loadBanner() async {
    if (_loading || _bannerAd != null) return;
    final adUnitId = KostoAdsService.bannerAdUnitId;
    if (adUnitId.isEmpty) return;

    _loading = true;
    final width = MediaQuery.sizeOf(context).width.truncate();
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);

    if (!mounted || size == null) {
      _loading = false;
      return;
    }

    final ad = BannerAd(
      adUnitId: adUnitId,
      request: const AdRequest(),
      size: size,
      listener: BannerAdListener(
        onAdLoaded: (loadedAd) {
          if (!mounted) {
            loadedAd.dispose();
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

    await ad.load();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _bannerAd;
    if (ad == null) return const SizedBox.shrink();

    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Center(
          child: SizedBox(
            width: ad.size.width.toDouble(),
            height: ad.size.height.toDouble(),
            child: AdWidget(ad: ad),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }
}


/// Punto de entrada visible solo cuando UMP exige que el usuario pueda
/// volver a abrir sus opciones de privacidad.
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
        if (snapshot.data != true) return const SizedBox.shrink();
        return IconButton(
          tooltip: 'Opciones de privacidad',
          onPressed: _openPrivacyOptions,
          icon: const Icon(Icons.privacy_tip_outlined),
        );
      },
    );
  }
}
