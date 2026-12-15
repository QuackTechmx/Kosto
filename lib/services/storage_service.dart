import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';

class StorageService {
  static const String _productsKey = 'saved_products';
  static const String _ingredientsKey = 'saved_master_ingredients';

  // --------------------------------------------------
  // PRODUCTOS
  // --------------------------------------------------

  static Future<void> saveProducts(List<Product> products) async {
    final prefs = await SharedPreferences.getInstance();

    final stringList = products
        .map((product) => jsonEncode(product.toJson()))
        .toList();

    await prefs.setStringList(_productsKey, stringList);
  }

  static Future<List<Product>> loadProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final stringList = prefs.getStringList(_productsKey);

    if (stringList == null) return [];

    return stringList.map((item) {
      final decoded = jsonDecode(item);
      return Product.fromJson(Map<String, dynamic>.from(decoded as Map));
    }).toList();
  }

  // --------------------------------------------------
  // CATÁLOGO MAESTRO DE INSUMOS
  // --------------------------------------------------

  static Future<void> saveMasterIngredients(
      List<MasterIngredient> items,
      ) async {
    final prefs = await SharedPreferences.getInstance();

    final stringList = items.map((item) => jsonEncode(item.toJson())).toList();

    await prefs.setStringList(_ingredientsKey, stringList);
  }

  static Future<List<MasterIngredient>> loadMasterIngredients() async {
    final prefs = await SharedPreferences.getInstance();
    final stringList = prefs.getStringList(_ingredientsKey);

    if (stringList == null) return [];

    final decodedItems = stringList.map((item) {
      return Map<String, dynamic>.from(jsonDecode(item) as Map);
    }).toList();

    final ingredients = decodedItems.map(MasterIngredient.fromJson).toList();

    // Migración de categorías para insumos antiguos.
    // Si un insumo aparece en productos de una sola categoría,
    // podemos inferir su categoría a partir de esos productos.
    final products = await loadProducts();

    final categoriesByName = <String, Set<ProductType>>{};

    for (final product in products) {
      for (final ingredient in product.ingredients) {
        final key = ingredient.name.trim().toLowerCase();

        if (key.isEmpty) continue;

        categoriesByName
            .putIfAbsent(key, () => <ProductType>{})
            .add(product.type);
      }
    }

    bool migrationNeeded = false;

    for (var i = 0; i < ingredients.length; i++) {
      final ingredient = ingredients[i];
      final original = decodedItems[i];

      // No sobrescribir categorías que ya estén guardadas.
      if (original.containsKey('category')) continue;

      final key = ingredient.name.trim().toLowerCase();
      final categories = categoriesByName[key];

      if (categories != null && categories.length == 1) {
        ingredient.category = categories.first;
        migrationNeeded = true;
      }
    }

    if (migrationNeeded) {
      await saveMasterIngredients(ingredients);
    }

    return ingredients;
  }

  // --------------------------------------------------
  // ACTUALIZACIÓN DE INSUMOS EN PRODUCTOS VINCULADOS
  // --------------------------------------------------

  static Future<void> updateIngredientInAllProducts(
      MasterIngredient updatedMaster,
      ) async {
    final products = await loadProducts();

    for (final product in products) {
      for (final ingredient in product.ingredients) {
        final linkedById =
            ingredient.masterIngredientId != null &&
                ingredient.masterIngredientId == updatedMaster.id;

        // Compatibilidad con recetas antiguas que todavía
        // no tienen guardado el identificador del insumo.
        final linkedByLegacyName =
            ingredient.masterIngredientId == null &&
                product.type == updatedMaster.category &&
                ingredient.name.trim().toLowerCase() ==
                    updatedMaster.name.trim().toLowerCase();

        if (!linkedById && !linkedByLegacyName) continue;

        ingredient.name = updatedMaster.name;
        ingredient.totalPaid = updatedMaster.totalPaid;
        ingredient.packageQty = updatedMaster.packageQty;
        ingredient.packageUnit = updatedMaster.packageUnit;

        ingredient.costInRecipe = _recalculateCost(
          totalPaid: ingredient.totalPaid,
          packageQty: ingredient.packageQty,
          packageUnit: ingredient.packageUnit,
          usedQty: ingredient.usedQty,
          usedUnit: ingredient.usedUnit,
        );
      }
    }

    await saveProducts(products);
  }

  // --------------------------------------------------
  // CÁLCULO DEL COSTO DE UN INSUMO
  // --------------------------------------------------

  static double _recalculateCost({
    required double totalPaid,
    required double packageQty,
    required String packageUnit,
    required double usedQty,
    required String usedUnit,
  }) {
    if (packageQty <= 0 || usedQty < 0 || totalPaid < 0) {
      return 0.0;
    }

    final package = _toBaseUnit(packageQty, packageUnit);
    final used = _toBaseUnit(usedQty, usedUnit);

    // No calcular costos con unidades incompatibles.
    if (package == null || used == null || package.family != used.family) {
      return 0.0;
    }

    return (totalPaid / package.quantity) * used.quantity;
  }

  static _UnitValue? _toBaseUnit(double quantity, String unit) {
    switch (unit) {
      case 'kg':
        return _UnitValue(quantity * 1000, 'mass');
      case 'g':
        return _UnitValue(quantity, 'mass');

      case 'L':
        return _UnitValue(quantity * 1000, 'volume');
      case 'ml':
        return _UnitValue(quantity, 'volume');

      case 'm':
        return _UnitValue(quantity * 100, 'length');
      case 'cm':
        return _UnitValue(quantity, 'length');

      case 'pza':
        return _UnitValue(quantity, 'piece');

      default:
        return null;
    }
  }
}

class _UnitValue {
  final double quantity;
  final String family;

  const _UnitValue(this.quantity, this.family);
}
