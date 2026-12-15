enum ProductType {
  recipe,
  pattern,
  printing3d,
  sublimation,
  handmade;

  String get label {
    switch (this) {
      case ProductType.recipe:
        return 'Recetas / Cocina';
      case ProductType.pattern:
        return 'Tejido / Patrones';
      case ProductType.printing3d:
        return 'Impresión 3D';
      case ProductType.sublimation:
        return 'Sublimación y personalizados';
      case ProductType.handmade:
        return 'Fabricación artesanal';
    }
  }
}

class MasterIngredient {
  final String id;
  String name;
  double totalPaid;
  double packageQty;
  String packageUnit;
  ProductType category;

  MasterIngredient({
    required this.id,
    required this.name,
    required this.totalPaid,
    required this.packageQty,
    required this.packageUnit,
    this.category = ProductType.recipe,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'totalPaid': totalPaid,
    'packageQty': packageQty,
    'packageUnit': packageUnit,
    'category': category.name,
  };

  factory MasterIngredient.fromJson(Map<String, dynamic> json) {
    final categoryName = json['category']?.toString();

    final category = ProductType.values.firstWhere(
          (type) => type.name == categoryName,
      orElse: () => ProductType.recipe,
    );

    return MasterIngredient(
      id:
      json['id']?.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: json['name']?.toString() ?? '',
      totalPaid: (json['totalPaid'] as num?)?.toDouble() ?? 0,
      packageQty: (json['packageQty'] as num?)?.toDouble() ?? 0,
      packageUnit: json['packageUnit']?.toString() ?? 'pza',
      category: category,
    );
  }
}

class Ingredient {
  String name;
  double totalPaid;
  double packageQty;
  String packageUnit;
  double usedQty;
  String usedUnit;
  double costInRecipe;
  String? masterIngredientId;

  Ingredient({
    required this.name,
    required this.totalPaid,
    required this.packageQty,
    required this.packageUnit,
    required this.usedQty,
    required this.usedUnit,
    required this.costInRecipe,
    this.masterIngredientId,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'totalPaid': totalPaid,
    'packageQty': packageQty,
    'packageUnit': packageUnit,
    'usedQty': usedQty,
    'usedUnit': usedUnit,
    'costInRecipe': costInRecipe,
    'masterIngredientId': masterIngredientId,
  };

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    return Ingredient(
      name: json['name']?.toString() ?? '',
      totalPaid: (json['totalPaid'] as num?)?.toDouble() ?? 0,
      packageQty: (json['packageQty'] as num?)?.toDouble() ?? 0,
      packageUnit: json['packageUnit']?.toString() ?? 'pza',
      usedQty: (json['usedQty'] as num?)?.toDouble() ?? 0,
      usedUnit: json['usedUnit']?.toString() ?? 'pza',
      costInRecipe: (json['costInRecipe'] as num?)?.toDouble() ?? 0,
      masterIngredientId: json['masterIngredientId']?.toString(),
    );
  }
}

class Product {
  final String id;
  final String name;
  final int portions;
  final double sellingPrice;
  final List<Ingredient> ingredients;
  final DateTime createdAt;
  final ProductType type;

  final double indirectExpensesPercentage;
  final double hoursSpent;
  final double hourlyRate;
  final double desiredMarginPercentage;

  // Datos de impresión 3D y máquinas.
  final double filamentGrams;
  final double printerPowerWatts;
  final double machineHours;
  final double electricityRatePerKwh;
  final double depreciationPerHour;
  final double failurePercentage;

  Product({
    required this.id,
    required this.name,
    required this.portions,
    required this.sellingPrice,
    required this.ingredients,
    required this.createdAt,
    this.type = ProductType.recipe,
    this.indirectExpensesPercentage = 0,
    this.hoursSpent = 0,
    this.hourlyRate = 31.17,
    this.desiredMarginPercentage = 0,
    this.filamentGrams = 0,
    this.printerPowerWatts = 150,
    this.machineHours = 0,
    this.electricityRatePerKwh = 2.50,
    this.depreciationPerHour = 0,
    this.failurePercentage = 0,
  });

  double get directCost {
    return ingredients.fold(
      0.0,
          (sum, ingredient) => sum + ingredient.costInRecipe,
    );
  }

  double get electricityCost {
    return printerPowerWatts * machineHours / 1000 * electricityRatePerKwh;
  }

  double get machineDepreciationCost {
    return machineHours * depreciationPerHour;
  }

  double get laborCost {
    return hoursSpent * hourlyRate;
  }

  double get additionalCostAmount {
    switch (type) {
      case ProductType.recipe:
        return directCost * indirectExpensesPercentage / 100;

      case ProductType.pattern:
        return laborCost;

      case ProductType.printing3d:
        return laborCost + electricityCost + machineDepreciationCost;

      case ProductType.sublimation:
        return directCost * indirectExpensesPercentage / 100 +
            laborCost +
            electricityCost +
            machineDepreciationCost;

      case ProductType.handmade:
        return directCost * indirectExpensesPercentage / 100 + laborCost;
    }
  }

  double get productionCost => directCost + additionalCostAmount;

  double get failureCost {
    if (type != ProductType.printing3d) return 0;

    final percentage = failurePercentage.clamp(0.0, 100.0);
    return productionCost * percentage / 100;
  }

  double get totalCost => productionCost + failureCost;

  double get costPerPortion {
    return totalCost / (portions > 0 ? portions : 1);
  }

  double get suggestedPricePerPortion {
    final margin = desiredMarginPercentage;

    if (margin < 0 || margin >= 100) return 0;

    return costPerPortion / (1 - margin / 100);
  }

  double get grossProfitPerPortion {
    return sellingPrice - costPerPortion;
  }

  double get marginPercentage {
    if (sellingPrice <= 0) return 0;

    return grossProfitPerPortion / sellingPrice * 100;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'portions': portions,
    'sellingPrice': sellingPrice,
    'ingredients': ingredients.map((e) => e.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'type': type.name,
    'indirectExpensesPercentage': indirectExpensesPercentage,
    'hoursSpent': hoursSpent,
    'hourlyRate': hourlyRate,
    'desiredMarginPercentage': desiredMarginPercentage,
    'filamentGrams': filamentGrams,
    'printerPowerWatts': printerPowerWatts,
    'machineHours': machineHours,
    'electricityRatePerKwh': electricityRatePerKwh,
    'depreciationPerHour': depreciationPerHour,
    'failurePercentage': failurePercentage,
  };

  factory Product.fromJson(Map<String, dynamic> json) {
    final typeName = json['type']?.toString();

    final type = ProductType.values.firstWhere(
          (value) => value.name == typeName,
      orElse: () => ProductType.recipe,
    );

    final rawIngredients = json['ingredients'];

    final ingredients = rawIngredients is List
        ? rawIngredients
        .whereType<Map>()
        .map(
          (item) => Ingredient.fromJson(Map<String, dynamic>.from(item)),
    )
        .toList()
        : <Ingredient>[];

    return Product(
      id:
      json['id']?.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: json['name']?.toString() ?? '',
      portions: (json['portions'] as num?)?.toInt() ?? 1,
      sellingPrice: (json['sellingPrice'] as num?)?.toDouble() ?? 0,
      ingredients: ingredients,
      createdAt:
      DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      type: type,
      indirectExpensesPercentage:
      (json['indirectExpensesPercentage'] as num?)?.toDouble() ?? 0,
      hoursSpent: (json['hoursSpent'] as num?)?.toDouble() ?? 0,
      hourlyRate: (json['hourlyRate'] as num?)?.toDouble() ?? 31.17,
      desiredMarginPercentage:
      (json['desiredMarginPercentage'] as num?)?.toDouble() ?? 0,
      filamentGrams: (json['filamentGrams'] as num?)?.toDouble() ?? 0,
      printerPowerWatts: (json['printerPowerWatts'] as num?)?.toDouble() ?? 150,
      machineHours: (json['machineHours'] as num?)?.toDouble() ?? 0,
      electricityRatePerKwh:
      (json['electricityRatePerKwh'] as num?)?.toDouble() ?? 2.50,
      depreciationPerHour:
      (json['depreciationPerHour'] as num?)?.toDouble() ?? 0,
      failurePercentage: (json['failurePercentage'] as num?)?.toDouble() ?? 0,
    );
  }
}
