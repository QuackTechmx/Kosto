import 'dart:async';

import 'package:flutter/material.dart';

import 'nuevos.dart';
import 'guardados.dart';
import 'ingredients_screen.dart';
import 'models/product.dart';
import 'services/storage_service.dart';
import 'services/ads_service.dart';
import 'widgets/kosto_banner_ad.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(KostoAdsService.initialize());
  runApp(const KostoApp());
}

class KostoColors {
  static const green = Color(0xFF657B58);
  static const greenDark = Color(0xFF40563A);
  static const greenSoft = Color(0xFFE8EDE2);
  static const sand = Color(0xFFF1E7D6);
  static const cream = Color(0xFFFAF8F2);
  static const ink = Color(0xFF30352C);
  static const muted = Color(0xFF77796F);
  static const line = Color(0xFFE6E2D8);
}

class KostoApp extends StatelessWidget {
  const KostoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: KostoColors.green,
      primary: KostoColors.green,
      secondary: const Color(0xFFB69B72),
      surface: KostoColors.cream,
    );

    return MaterialApp(
      title: 'Kosto',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: KostoColors.cream,
        appBarTheme: const AppBarTheme(
          backgroundColor: KostoColors.cream,
          foregroundColor: KostoColors.ink,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: KostoColors.line),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: KostoColors.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: KostoColors.line),
          ),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<Product>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _productsFuture = StorageService.loadProducts();
  }

  Future<void> _refreshProducts() async {
    setState(() {
      _productsFuture = StorageService.loadProducts();
    });
    await _productsFuture;
  }

  Future<void> _openNewProduct({ProductType? type}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NewProductScreen(initialType: type),
      ),
    );
    if (mounted) await _refreshProducts();
  }

  void _openSaved() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SavedProductsScreen()),
    ).then((_) {
      if (mounted) _refreshProducts();
    });
  }

  void _openIngredients() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const IngredientsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: KostoColors.green,
          onRefresh: _refreshProducts,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _topBar(),
                    const SizedBox(height: 28),
                    const Text(
                      'Dale valor a lo que haces.',
                      style: TextStyle(
                        color: KostoColors.ink,
                        fontSize: 27,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _newProductBanner(),
                    const SizedBox(height: 28),
                    _sectionHeader('Elige tu actividad', null, null),
                    const SizedBox(height: 14),
                    _categoryGrid(),
                    const SizedBox(height: 28),
                    _sectionHeader('Actividad reciente', null, null),
                    const SizedBox(height: 14),
                    _recentActivityCard(),
                    const SizedBox(height: 10),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const KostoBannerAd(),
          _bottomNavigation(),
        ],
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            'assets/icon.png',
            width: 46,
            height: 46,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 12),
        const Text(
          'Kosto',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
            color: KostoColors.ink,
          ),
        ),
        const Spacer(),
        const KostoPrivacyOptionsEntryPoint(),
      ],
    );
  }

  Widget _newProductBanner() {
    return Material(
      color: KostoColors.green,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: _openNewProduct,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'EMPIEZA AQUÍ',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 13),
                    const Text(
                      'Calcula tu\npróximo producto',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Materiales, tiempo y ganancia.',
                      style: TextStyle(color: Color(0xFFE8EDE2), fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: KostoColors.cream,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Nuevo cálculo',
                            style: TextStyle(
                              color: KostoColors.greenDark,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(width: 7),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: KostoColors.greenDark,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.auto_graph_rounded,
                color: Color(0xFFD8E2CF),
                size: 72,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, String? action, VoidCallback? onTap) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: KostoColors.ink,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              foregroundColor: KostoColors.greenDark,
              padding: EdgeInsets.zero,
            ),
            child: Text(
              action,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }

  Widget _categoryGrid() {
    final categories = [
      _CategoryData(
        'Cocina y recetas',
        Icons.restaurant_menu_rounded,
        const Color(0xFFF1E3D2),
        ProductType.recipe,
      ),
      _CategoryData(
        'Tejido y patrones',
        Icons.checkroom_outlined,
        const Color(0xFFE8E5F0),
        ProductType.pattern,
      ),
      _CategoryData(
        'Impresión 3D',
        Icons.view_in_ar_outlined,
        const Color(0xFFE0E9EE),
        ProductType.printing3d,
      ),
      _CategoryData(
        'Sublimación y personalizados',
        Icons.print_outlined,
        const Color(0xFFEDE7D8),
        ProductType.sublimation,
      ),
      _CategoryData(
        'Fabricación artesanal',
        Icons.handyman_outlined,
        const Color(0xFFE8EDE2),
        ProductType.handmade,
      ),
    ];

    return GridView.builder(
      itemCount: categories.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.55,
      ),
      itemBuilder: (context, index) {
        final item = categories[index];

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: () => _openNewProduct(type: item.type),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: KostoColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: item.color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      item.icon,
                      color: KostoColors.greenDark,
                      size: 20,
                    ),
                  ),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: KostoColors.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _recentActivityCard() {
    return FutureBuilder<List<Product>>(
      future: _productsFuture,
      builder: (context, snapshot) {
        final saved = snapshot.data ?? [];
        final recent = saved.isNotEmpty ? saved.last : null;
        final hasNoProducts = recent == null;

        if (hasNoProducts) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: KostoColors.line),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.insights_outlined,
                  size: 32,
                  color: KostoColors.green,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Aún no tienes cálculos guardados',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: KostoColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tu actividad más reciente aparecerá aquí.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: KostoColors.muted, fontSize: 12),
                ),
              ],
            ),
          );
        }

        final title = recent!.name;
        final cost = recent.totalCost;
        final sale = recent.sellingPrice * recent.portions;
        final profit = sale - cost;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: KostoColors.sand.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE3D5C1)),
          ),
          child: Row(
            children: [
              Container(
                width: 72,
                height: 78,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9B18B),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.cake_outlined,
                  size: 38,
                  color: Color(0xFF6C4A32),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ÚLTIMO PRODUCTO',
                      style: const TextStyle(
                        color: KostoColors.greenDark,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: KostoColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _moneyLabel('Costo', cost)),
                        Expanded(child: _moneyLabel('Precio', sale)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ganancia ${_currency(profit)}',
                      style: const TextStyle(
                        color: KostoColors.greenDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _moneyLabel(String label, double value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: KostoColors.muted, fontSize: 10),
        ),
        const SizedBox(height: 2),
        Text(
          _currency(value),
          style: const TextStyle(
            color: KostoColors.ink,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  String _currency(double value) => '\$${value.toStringAsFixed(2)}';

  Widget _bottomNavigation() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: KostoColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 5),
          child: Row(
            children: [
              _navItem(Icons.home_rounded, 'Inicio', true, () {}),
              _navItem(
                Icons.add_circle_outline_rounded,
                'Calcular',
                false,
                    () => _openNewProduct(),
              ),
              _navItem(
                Icons.inventory_2_outlined,
                'Productos',
                false,
                _openSaved,
              ),
              _navItem(
                Icons.kitchen_outlined,
                'Insumos',
                false,
                _openIngredients,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(
      IconData icon,
      String label,
      bool selected,
      VoidCallback onTap,
      ) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? KostoColors.greenDark : KostoColors.muted,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? KostoColors.greenDark : KostoColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryData {
  final String title;
  final IconData icon;
  final Color color;
  final ProductType type;

  const _CategoryData(this.title, this.icon, this.color, this.type);
}
