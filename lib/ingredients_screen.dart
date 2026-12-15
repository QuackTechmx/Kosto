import 'package:flutter/material.dart';

import 'models/product.dart';
import 'services/storage_service.dart';
import 'widgets/kosto_banner_ad.dart';
import 'widgets/kosto_bottom_navigation.dart';
import 'guardados.dart';
import 'nuevos.dart';

class IngredientsScreen extends StatefulWidget {
  const IngredientsScreen({super.key});

  @override
  State<IngredientsScreen> createState() => _IngredientsScreenState();
}

class _IngredientsScreenState extends State<IngredientsScreen> {
  late Future<List<MasterIngredient>> _ingredientsFuture;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _costController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController();

  String _unit = 'kg';

  final List<String> _units = ['pza', 'g', 'kg', 'ml', 'L', 'cm', 'm'];

  @override
  void initState() {
    super.initState();
    _ingredientsFuture = StorageService.loadMasterIngredients();
  }

  void _reloadIngredients() {
    setState(() {
      _ingredientsFuture = StorageService.loadMasterIngredients();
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
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const SavedProductsScreen()),
        );
        break;
      case 3:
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

  Future<void> _openEditModal(MasterIngredient item) async {
    _nameController.text = item.name;
    _costController.text = item.totalPaid.toString();
    _qtyController.text = item.packageQty.toString();
    _unit = _units.contains(item.packageUnit) ? item.packageUnit : 'pza';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Editar ${item.name}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.of(sheetContext).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Categoría: ${_categoryName(item.category)}',
                        style: TextStyle(
                          color: _categoryColor(item.category),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del material',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _costController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Costo total de compra',
                          prefixText: '\$ ',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: _qtyController,
                              keyboardType:
                              const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Cantidad comprada',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String>(
                              value: _unit,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Unidad',
                                border: OutlineInputBorder(),
                              ),
                              items: _units.map((unit) {
                                return DropdownMenuItem<String>(
                                  value: unit,
                                  child: Text(unit),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value == null) return;
                                setModalState(() => _unit = value);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Guardar cambios'),
                          onPressed: () async {
                            final name = _nameController.text.trim();
                            final cost =
                                double.tryParse(
                                  _costController.text.trim().replaceAll(
                                    ',',
                                    '.',
                                  ),
                                ) ??
                                    -1;
                            final quantity =
                                double.tryParse(
                                  _qtyController.text.trim().replaceAll(
                                    ',',
                                    '.',
                                  ),
                                ) ??
                                    0;

                            if (name.isEmpty || cost < 0 || quantity <= 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Revisa el nombre, el costo y la cantidad.',
                                  ),
                                ),
                              );
                              return;
                            }

                            try {
                              final updatedItem = MasterIngredient(
                                id: item.id,
                                name: name,
                                totalPaid: cost,
                                packageQty: quantity,
                                packageUnit: _unit,
                                category: item.category,
                              );

                              final currentList =
                              await StorageService.loadMasterIngredients();

                              final index = currentList.indexWhere(
                                    (ingredient) => ingredient.id == item.id,
                              );

                              if (index != -1) {
                                currentList[index] = updatedItem;
                              } else {
                                currentList.add(updatedItem);
                              }

                              await StorageService.saveMasterIngredients(
                                currentList,
                              );

                              await StorageService.updateIngredientInAllProducts(
                                updatedItem,
                              );

                              if (!mounted) return;

                              Navigator.of(sheetContext).pop();
                              _reloadIngredients();

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Material y productos vinculados actualizados.',
                                  ),
                                ),
                              );
                            } catch (e) {
                              if (!mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'No se pudo actualizar el material: $e',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _ingredientCard(MasterIngredient item) {
    final color = _categoryColor(item.category);

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(Icons.shopping_bag_outlined, color: color),
        ),
        title: Text(
          item.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Compra: ${item.packageQty} ${item.packageUnit}'
              ' por \$${item.totalPaid.toStringAsFixed(2)}',
        ),
        trailing: IconButton(
          icon: const Icon(Icons.edit_outlined),
          tooltip: 'Editar material',
          onPressed: () => _openEditModal(item),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ingredientes y materiales'),
      ),
      body: FutureBuilder<List<MasterIngredient>>(
        future: _ingredientsFuture,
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
                    const Text('No se pudieron cargar los materiales.'),
                    const SizedBox(height: 8),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _reloadIngredients,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }

          final ingredients = snapshot.data ?? [];

          if (ingredients.isEmpty) {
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
                      'No hay materiales registrados todavía.\n'
                          'Se añadirán al guardar un producto.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 15),
                    ),
                  ],
                ),
              ),
            );
          }

          final sections = <Widget>[];

          for (final type in ProductType.values) {
            final categoryItems =
            ingredients.where((item) => item.category == type).toList()
              ..sort(
                    (a, b) =>
                    a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              );

            if (categoryItems.isEmpty) continue;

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
                    categoryItems.length == 1
                        ? '1 material'
                        : '${categoryItems.length} materiales',
                  ),
                  children: [
                    const Divider(height: 1),
                    ...categoryItems.map(_ingredientCard),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              _reloadIngredients();
              await _ingredientsFuture;
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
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
            currentIndex: 3,
            onTap: _handleBottomNavigation,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _costController.dispose();
    _qtyController.dispose();
    super.dispose();
  }
}
