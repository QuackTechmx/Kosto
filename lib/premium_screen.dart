import 'package:flutter/material.dart';

import 'services/premium_service.dart';

class KostoPremiumScreen extends StatelessWidget {
  const KostoPremiumScreen({super.key});

  static const Color _green = Color(0xFF657B58);
  static const Color _greenDark = Color(0xFF40563A);
  static const Color _cream = Color(0xFFFAF8F2);
  static const Color _ink = Color(0xFF30352C);
  static const Color _muted = Color(0xFF77796F);
  static const Color _line = Color(0xFFE6E2D8);

  Future<void> _buy(BuildContext context) async {
    await KostoPremiumService.instance.buyRemoveAds();
  }

  Future<void> _restore(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await KostoPremiumService.instance.restorePurchases();

    if (!context.mounted) return;

    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Se solicitó la restauración. Si tienes una compra, se activará automáticamente.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final premium = KostoPremiumService.instance;

    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        title: const Text('Kosto sin anuncios'),
        backgroundColor: _cream,
        foregroundColor: _ink,
      ),
      body: AnimatedBuilder(
        animation: premium,
        builder: (context, _) {
          final product = premium.product;
          final canBuy = premium.isAvailable &&
              product != null &&
              !premium.isLoading &&
              !premium.isPurchasing &&
              !premium.isPremium;

          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _green,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: const Icon(
                          Icons.workspace_premium_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Más concentración.\nCero interrupciones.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 27,
                          height: 1.13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Disfruta Kosto sin anuncios y concéntrate en lo importante: tus costos y tus ganancias.',
                        style: TextStyle(
                          color: Color(0xFFE8EDE2),
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Una compra. Un beneficio permanente.',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                _benefit(
                  Icons.block_rounded,
                  'Sin banners',
                  'Desaparecen los anuncios de la parte inferior.',
                ),
                _benefit(
                  Icons.picture_as_pdf_outlined,
                  'PDF sin interrupciones',
                  'Genera y comparte tus documentos sin anuncios intersticiales.',
                ),
                _benefit(
                  Icons.all_inclusive_rounded,
                  'Todas las herramientas',
                  'No se bloquea ninguna función de Kosto.',
                ),
                _benefit(
                  Icons.restore_rounded,
                  'Compra restaurable',
                  'Recupera el beneficio con la misma cuenta de la tienda.',
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _line),
                  ),
                  child: Column(
                    children: [
                      if (premium.isPremium) ...[
                        const Icon(
                          Icons.verified_rounded,
                          color: _green,
                          size: 42,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Kosto sin anuncios está activo',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _greenDark,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Gracias por apoyar el desarrollo de Kosto.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                      ] else ...[
                        const Text(
                          'Desbloqueo permanente',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (premium.isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: CircularProgressIndicator(color: _green),
                          )
                        else if (product != null)
                          Text(
                            product.price,
                            style: const TextStyle(
                              color: _greenDark,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                            ),
                          )
                        else
                          const Text(
                            'Próximamente disponible',
                            style: TextStyle(
                              color: _muted,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: canBuy ? () => _buy(context) : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: _green,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: _line,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: premium.isPurchasing
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Eliminar anuncios para siempre',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: premium.isAvailable && !premium.isRestoring
                              ? () => _restore(context)
                              : null,
                          child: Text(
                            premium.isRestoring
                                ? 'Restaurando compra...'
                                : 'Restaurar compra',
                            style: const TextStyle(
                              color: _greenDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (premium.errorMessage != null && !premium.isPremium) ...[
                  const SizedBox(height: 12),
                  Text(
                    premium.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF9A4D3A),
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                const Text(
                  'La compra se procesa de forma segura a través de la tienda correspondiente. El precio final y la moneda se muestran antes de confirmar el pago.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _benefit(IconData icon, String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE8EDE2),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: _greenDark, size: 21),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
