import 'package:flutter/material.dart';

import 'models/product.dart';
import 'services/storage_service.dart';
import 'services/pdf_service.dart';
import 'services/logo_service.dart';
import 'nuevos.dart';
import 'widgets/kosto_banner_ad.dart';
import 'widgets/kosto_bottom_navigation.dart';
import 'ingredients_screen.dart';

class SavedProductsScreen extends StatefulWidget {
  const SavedProductsScreen({super.key});

  @override
  State<SavedProductsScreen> createState() => _SavedProductsScreenState();
}

class _SavedProductsScreenState extends State<SavedProductsScreen> {
  late Future<List<Product>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _productsFuture = StorageService.loadProducts();
  }

  void _loadProducts() {
    setState(() {
      _productsFuture = StorageService.loadProducts();
    });
  }

  void _handleBottomNavigation(int index) {
    switch (index) {
      case 0:
        Navigator.of(context).popUntil((route) => route.isFirst);
        break;
      case 1:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NewProductScreen()),
        );
        break;
      case 2:
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const IngredientsScreen()),
        );
        break;
    }
  }

  String _categoryName(ProductType type) {
    switch (type) {
      case ProductType.recipe:
        return 'Cocina y recetas';
      case ProductType.pattern:
        return 'Tejido y patrones';
      case ProductType.printing3d:
        return 'Impresión 3D';
      case ProductType.sublimation:
        return 'Sublimación y personalizados';
      case ProductType.handmade:
        return 'Fabricación artesanal';
    }
  }

  IconData _categoryIcon(ProductType type) {
    switch (type) {
      case ProductType.recipe:
        return Icons.restaurant_menu;
      case ProductType.pattern:
        return Icons.checkroom;
      case ProductType.printing3d:
        return Icons.view_in_ar;
      case ProductType.sublimation:
        return Icons.print;
      case ProductType.handmade:
        return Icons.handyman_outlined;
    }
  }

  Color _categoryColor(ProductType type) {
    switch (type) {
      case ProductType.recipe:
        return Colors.green;
      case ProductType.pattern:
        return Colors.purple;
      case ProductType.printing3d:
        return Colors.blue;
      case ProductType.sublimation:
        return Colors.deepOrange;
      case ProductType.handmade:
        return Colors.brown;
    }
  }

  String _unitLabel(ProductType type) {
    return type == ProductType.recipe ? 'porción(es)' : 'pieza(s)';
  }

  Future<void> _editProduct(Product product) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NewProductScreen(productToEdit: product),
      ),
    );

    if (result == true && mounted) {
      _loadProducts();
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar producto'),
          content: Text(
            '¿Quieres eliminar "${product.name}"? '
                'Esta acción no se puede deshacer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      final products = await StorageService.loadProducts();

      products.removeWhere((item) => item.id == product.id);

      await StorageService.saveProducts(products);

      if (!mounted) return;

      _loadProducts();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Producto eliminado.')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo eliminar el producto: $e')),
      );
    }
  }

  Future<void> _showPdfOptionsDialog(Product product) async {
    String documentType = 'Cotización';
    final clientController = TextEditingController();

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              return AlertDialog(
                title: const Row(
                  children: [
                    Icon(Icons.picture_as_pdf, color: Colors.purple),
                    SizedBox(width: 8),
                    Text('Generar PDF'),
                  ],
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tipo de documento:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment<String>(
                            value: 'Cotización',
                            label: Text('Cotización'),
                            icon: Icon(Icons.request_quote_outlined),
                          ),
                          ButtonSegment<String>(
                            value: 'Nota de Venta',
                            label: Text('Nota de venta'),
                            icon: Icon(Icons.receipt_long_outlined),
                          ),
                        ],
                        selected: {documentType},
                        onSelectionChanged: (selection) {
                          setDialogState(() {
                            documentType = selection.first;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: clientController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del cliente',
                          hintText: 'Ej. Juan Pérez',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton.icon(
                    onPressed: () async {
                      final clientName = clientController.text.trim();
                      Navigator.pop(dialogContext);

                      try {
                        await PdfService.printQuote(
                          product,
                          documentType: documentType,
                          clientName: clientName.isEmpty ? null : clientName,
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('No se pudo generar el PDF: $e'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Generar'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      clientController.dispose();
    }
  }

  Future<void> _manageLogo() async {
    final currentLogo = await LogoService.getLogoPath();

    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Logo para documentos',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  currentLogo != null
                      ? 'Tienes un logo guardado. Puedes cambiarlo o eliminarlo.'
                      : 'Añade un logo para personalizar tus PDF.',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library,
                    color: Colors.purple,
                  ),
                  title: Text(
                    currentLogo != null ? 'Cambiar logo' : 'Seleccionar logo',
                  ),
                  onTap: () async {
                    Navigator.pop(sheetContext);

                    final path = await LogoService.pickAndSaveLogo();

                    if (path != null && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Logo guardado correctamente.'),
                        ),
                      );
                    }
                  },
                ),
                if (currentLogo != null)
                  ListTile(
                    leading: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    title: const Text(
                      'Eliminar logo actual',
                      style: TextStyle(color: Colors.red),
                    ),
                    onTap: () async {
                      Navigator.pop(sheetContext);

                      await LogoService.removeLogo();

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Logo eliminado.')),
                        );
                      }
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _productCard(Product product) {
    final unitLabel = _unitLabel(product.type);
    final totalSellingPrice = product.sellingPrice * product.portions;
    final color = _categoryColor(product.type);

    return Card(
      margin: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: ExpansionTile(
        initiallyExpanded: false,
        leading: Icon(_categoryIcon(product.type), color: color),
        title: Text(
          product.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Rendimiento: ${product.portions} $unitLabel'
              ' • \$${product.sellingPrice.toStringAsFixed(2)}/u',
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                Text(
                  product.type == ProductType.recipe
                      ? 'Desglose de ingredientes'
                      : 'Desglose de materiales',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (product.ingredients.isEmpty)
                  const Text('Este producto no tiene materiales registrados.')
                else
                  ...product.ingredients.map((ingredient) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${ingredient.name} '
                                  '(${ingredient.usedQty} ${ingredient.usedUnit})',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '\$${ingredient.costInRecipe.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    );
                  }),
                const Divider(),
                _summaryRow(
                  'Precio por $unitLabel',
                  '\$${product.sellingPrice.toStringAsFixed(2)}',
                  bold: true,
                ),
                _summaryRow(
                  'Total por ${product.portions} $unitLabel',
                  '\$${totalSellingPrice.toStringAsFixed(2)}',
                  color: Colors.green.shade800,
                  bold: true,
                ),
                _summaryRow(
                  'Costo total de producción',
                  '\$${product.totalCost.toStringAsFixed(2)}',
                ),
                _summaryRow(
                  'Costo por unidad',
                  '\$${product.costPerPortion.toStringAsFixed(2)}',
                ),
                _summaryRow(
                  'Ganancia bruta por unidad',
                  '\$${product.grossProfitPerPortion.toStringAsFixed(2)}',
                  color: product.grossProfitPerPortion >= 0
                      ? Colors.green.shade800
                      : Colors.red,
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => _showPdfOptionsDialog(product),
                      icon: const Icon(Icons.picture_as_pdf, size: 18),
                      label: const Text('PDF'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _editProduct(product),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Editar'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _deleteProduct(product),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Eliminar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(
      String label,
      String value, {
        Color? color,
        bool bold = false,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos guardados'),
        actions: [
          IconButton(
            onPressed: _manageLogo,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            tooltip: 'Configurar logo de documentos',
          ),
        ],
      ),
      body: FutureBuilder<List<Product>>(
        future: _productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 12),
                    const Text('Ocurrió un error al cargar los productos.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadProducts,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }

          final products = snapshot.data ?? [];

          if (products.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 64,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No hay productos guardados todavía.',
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  ],
                ),
              ),
            );
          }

          final sections = <Widget>[];

          for (final type in ProductType.values) {
            final categoryProducts =
            products.where((product) => product.type == type).toList()
              ..sort(
                    (a, b) =>
                    a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              );

            if (categoryProducts.isEmpty) continue;

            final color = _categoryColor(type);

            sections.add(
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  initiallyExpanded: false,
                  leading: CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.12),
                    child: Icon(_categoryIcon(type), color: color),
                  ),
                  title: Text(
                    _categoryName(type),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    categoryProducts.length == 1
                        ? '1 producto'
                        : '${categoryProducts.length} productos',
                  ),
                  children: [
                    const Divider(height: 1),
                    ...categoryProducts.map(_productCard),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              _loadProducts();
              await _productsFuture;
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: sections,
            ),
          );
        },
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const KostoBannerAd(),
          KostoBottomNavigation(
            currentIndex: 2,
            onTap: _handleBottomNavigation,
          ),
        ],
      ),
    );
  }
}
