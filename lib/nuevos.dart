import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/product.dart';
import 'services/storage_service.dart';

class NewProductScreen extends StatefulWidget {
  final Product? productToEdit;
  final ProductType? initialType;

  const NewProductScreen({
    super.key,
    this.productToEdit,
    this.initialType,
  });

  @override
  State<NewProductScreen> createState() => _NewProductScreenState();
}

class _NewProductScreenState extends State<NewProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _quantity = TextEditingController(text: '1');
  final _indirect = TextEditingController(text: '10');
  final _hours = TextEditingController(text: '1');
  final _hourlyRate = TextEditingController(text: '31.17');
  final _power = TextEditingController(text: '150');
  final _electricityRate = TextEditingController(text: '2.50');
  final _depreciation = TextEditingController(text: '0');
  final _failure = TextEditingController(text: '0');
  final _margin = TextEditingController(text: '50');

  ProductType _type = ProductType.recipe;

  List<Ingredient> _ingredients = [];
  List<MasterIngredient> _master = [];
  List<SublimationMachine> _machines = [];
  List<SublimationMachineUse> _machineUses = [];

  bool _loading = true;
  bool _saving = false;

  bool get _editing => widget.productToEdit != null;
  bool get _recipe => _type == ProductType.recipe;
  bool get _printing3d => _type == ProductType.printing3d;
  bool get _sublimation => _type == ProductType.sublimation;
  bool get _labor => !_recipe;

  double _num(TextEditingController controller, [double fallback = 0]) {
    return double.tryParse(controller.text.trim().replaceAll(',', '.')) ??
        fallback;
  }

  int get _qty => int.tryParse(_quantity.text) ?? 1;

  double get _materialCost =>
      _ingredients.fold(0.0, (sum, item) => sum + item.costInRecipe);

  double get _laborCost => _num(_hours) * _num(_hourlyRate, 31.17);

  double get _indirectCost => _materialCost * _num(_indirect) / 100;

  double get _machineHours =>
      _machineUses.fold(0.0, (sum, use) => sum + use.minutes / 60);

  double get _energyKwh => _machineUses.fold(0.0, (sum, use) {
    final matches = _machines.where((m) => m.id == use.machineId);

    if (matches.isEmpty || use.minutes <= 0) {
      return sum;
    }

    return sum + matches.first.powerWatts * use.minutes / 60 / 1000;
  });

  double get _electricityCost {
    if (_sublimation) {
      return _energyKwh * _num(_electricityRate, 2.50);
    }

    if (_printing3d) {
      return _num(_power, 150) *
          _num(_hours) /
          1000 *
          _num(_electricityRate, 2.50);
    }

    return 0;
  }

  double get _depreciationCost =>
      (_sublimation ? _machineHours : _num(_hours)) * _num(_depreciation);

  bool get _indirectCosts =>
      _recipe || _sublimation || _type == ProductType.handmade;

  double get _additionalCost {
    var total = 0.0;

    if (_indirectCosts) total += _indirectCost;
    if (_labor) total += _laborCost;

    if (_sublimation || _printing3d) {
      total += _electricityCost + _depreciationCost;
    }

    return total;
  }

  double get _productionCost => _materialCost + _additionalCost;

  double get _failureCost => _printing3d
      ? _productionCost * (_num(_failure).clamp(0.0, 100.0) / 100)
      : 0;

  double get _totalCost => _productionCost + _failureCost;

  double get _unitCost => _totalCost / (_qty > 0 ? _qty : 1);

  double get _salePrice => _num(_price);

  double get _profit => _salePrice - _unitCost;

  double get _currentMargin => _salePrice <= 0 ? 0 : _profit / _salePrice * 100;

  double get _suggestedPrice {
    final margin = _num(_margin);

    if (margin < 0 || margin >= 100) return 0;

    return _unitCost / (1 - margin / 100);
  }

  List<String> get _units {
    switch (_type) {
      case ProductType.recipe:
        return ['pza', 'g', 'kg', 'ml', 'L'];
      case ProductType.pattern:
        return ['pza', 'g', 'kg', 'm', 'cm'];
      case ProductType.printing3d:
        return ['pza', 'g', 'kg'];
      case ProductType.sublimation:
      case ProductType.handmade:
        return ['pza', 'g', 'kg', 'ml', 'L', 'cm', 'm'];
    }
  }

  @override
  void initState() {
    super.initState();

    final product = widget.productToEdit;

    if (product != null) {
      _type = product.type;
      _name.text = product.name;
      _price.text = product.sellingPrice.toString();
      _quantity.text = product.portions.toString();
      _indirect.text = product.indirectExpensesPercentage.toString();
      _hours.text = product.hoursSpent.toString();
      _hourlyRate.text = product.hourlyRate.toString();
      _power.text = product.printerPowerWatts.toString();
      _electricityRate.text = product.electricityRatePerKwh.toString();
      _depreciation.text = product.depreciationPerHour.toString();
      _failure.text = product.failurePercentage.toString();
      _margin.text = product.desiredMarginPercentage.toString();
      _ingredients = List<Ingredient>.from(product.ingredients);
    } else if (widget.initialType != null) {
      _type = widget.initialType!;
    }

    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final master = await StorageService.loadMasterIngredients();
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('kosto_sublimation_machines');

      final machines = <SublimationMachine>[];

      if (raw != null) {
        final decoded = jsonDecode(raw);

        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              machines.add(
                SublimationMachine.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
        }
      }

      final uses = <SublimationMachineUse>[];
      final product = widget.productToEdit;

      if (product != null &&
          product.type == ProductType.sublimation &&
          product.machineHours > 0) {
        final legacyId = 'legacy-${product.id}';

        machines.removeWhere((m) => m.id == legacyId);

        machines.add(
          SublimationMachine(
            id: legacyId,
            name: 'Máquina anterior del proyecto',
            powerWatts: product.printerPowerWatts,
          ),
        );

        uses.add(
          SublimationMachineUse(
            machineId: legacyId,
            minutes: product.machineHours * 60,
          ),
        );
      }

      if (!mounted) return;

      setState(() {
        _master = master;
        _machines = machines;
        _machineUses = uses;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudieron cargar los datos: $e')),
      );
    }
  }

  Future<void> _persistMachines() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      'kosto_sublimation_machines',
      jsonEncode(
        _machines
            .where((m) => !m.id.startsWith('legacy-'))
            .map((m) => m.toJson())
            .toList(),
      ),
    );
  }

  Future<void> _addMachine() async {
    final nameController = TextEditingController();
    final wattsController = TextEditingController(text: '1000');
    final formKey = GlobalKey<FormState>();

    try {
      final machine = await showDialog<SublimationMachine>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Configurar máquina'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de la máquina',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Escribe un nombre'
                        : null,
                  ),
                  TextFormField(
                    controller: wattsController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Potencia en watts (W)',
                    ),
                    validator: (value) {
                      final watts =
                          double.tryParse((value ?? '').replaceAll(',', '.')) ??
                              0;

                      return watts <= 0 ? 'Debe ser mayor que cero' : null;
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;

                  Navigator.pop(
                    dialogContext,
                    SublimationMachine(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      name: nameController.text.trim(),
                      powerWatts: double.parse(
                        wattsController.text.replaceAll(',', '.'),
                      ),
                    ),
                  );
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      );

      if (machine == null || !mounted) return;

      setState(() {
        _machines.add(machine);
        _machineUses.add(
          SublimationMachineUse(machineId: machine.id, minutes: 5),
        );
      });

      await _persistMachines();
    } finally {
      // Se retrasa la eliminación hasta que Flutter termine de retirar
      // los campos de texto del diálogo.
      Future.delayed(const Duration(milliseconds: 400), () {
        nameController.dispose();
        wattsController.dispose();
      });
    }
  }

  double? _baseQuantity(double quantity, String unit) {
    switch (unit) {
      case 'kg':
      case 'L':
        return quantity * 1000;
      case 'm':
        return quantity * 100;
      case 'g':
      case 'ml':
      case 'cm':
      case 'pza':
        return quantity;
      default:
        return null;
    }
  }

  String _family(String unit) {
    if (unit == 'kg' || unit == 'g') return 'weight';
    if (unit == 'L' || unit == 'ml') return 'volume';
    if (unit == 'm' || unit == 'cm') return 'length';
    if (unit == 'pza') return 'piece';
    return unit;
  }

  double _materialPrice(
      double paid,
      double packageQty,
      String packageUnit,
      double usedQty,
      String usedUnit,
      ) {
    if (paid < 0 ||
        packageQty <= 0 ||
        usedQty <= 0 ||
        _family(packageUnit) != _family(usedUnit)) {
      return 0;
    }

    final packageBase = _baseQuantity(packageQty, packageUnit);
    final usedBase = _baseQuantity(usedQty, usedUnit);

    if (packageBase == null || usedBase == null || packageBase <= 0) {
      return 0;
    }

    return paid / packageBase * usedBase;
  }

  Future<void> _addMaterial({int? editIndex}) async {
    final editing = editIndex != null;
    final old = editing ? _ingredients[editIndex] : null;

    final nameController = TextEditingController(text: old?.name ?? '');
    final paidController = TextEditingController(
      text: old?.totalPaid.toString() ?? '',
    );
    final packageQtyController = TextEditingController(
      text: old?.packageQty.toString() ?? '',
    );
    final usedQtyController = TextEditingController(
      text: old?.usedQty.toString() ?? '',
    );

    String packageUnit = _units.contains(old?.packageUnit)
        ? old!.packageUnit
        : _units.first;

    String usedUnit = _units.contains(old?.usedUnit)
        ? old!.usedUnit
        : packageUnit;

    String? masterId = old?.masterIngredientId;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              final availableMaster = _master
                  .where((item) => item.category == _type)
                  .toList();

              return AlertDialog(
                title: Text(editing ? 'Editar material' : 'Agregar material'),
                content: SizedBox(
                  width: 500,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (availableMaster.isNotEmpty)
                          DropdownButtonFormField<String>(
                            key: ValueKey('master-${_type.name}-$masterId'),
                            value:
                            availableMaster.any(
                                  (item) => item.id == masterId,
                            )
                                ? masterId
                                : null,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Material guardado (opcional)',
                              border: OutlineInputBorder(),
                            ),
                            items: availableMaster.map((item) {
                              return DropdownMenuItem<String>(
                                value: item.id,
                                child: Text(
                                  item.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (id) {
                              final matches = availableMaster.where(
                                    (item) => item.id == id,
                              );

                              final selected = matches.isEmpty
                                  ? null
                                  : matches.first;

                              setDialogState(() {
                                masterId = id;

                                if (selected != null) {
                                  nameController.text = selected.name;
                                  paidController.text = selected.totalPaid
                                      .toString();
                                  packageQtyController.text = selected
                                      .packageQty
                                      .toString();

                                  packageUnit =
                                  _units.contains(selected.packageUnit)
                                      ? selected.packageUnit
                                      : _units.first;

                                  usedUnit = packageUnit;
                                }
                              });
                            },
                          ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre del material',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: paidController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Costo pagado',
                            prefixText: '\$ ',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: packageQtyController,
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
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('package-$packageUnit'),
                                value: packageUnit,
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

                                  setDialogState(() {
                                    packageUnit = value;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: usedQtyController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Cantidad usada',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          key: ValueKey('used-$usedUnit'),
                          value: usedUnit,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Unidad usada',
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

                            setDialogState(() {
                              usedUnit = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: () {
                      final materialName = nameController.text.trim();

                      final cost =
                          double.tryParse(
                            paidController.text.replaceAll(',', '.'),
                          ) ??
                              -1;

                      final packageAmount =
                          double.tryParse(
                            packageQtyController.text.replaceAll(',', '.'),
                          ) ??
                              0;

                      final usedAmount =
                          double.tryParse(
                            usedQtyController.text.replaceAll(',', '.'),
                          ) ??
                              0;

                      if (materialName.isEmpty ||
                          cost < 0 ||
                          packageAmount <= 0 ||
                          usedAmount <= 0) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Revisa el nombre, costo y cantidades.',
                            ),
                          ),
                        );
                        return;
                      }

                      if (_family(packageUnit) != _family(usedUnit)) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Las unidades deben ser compatibles.',
                            ),
                          ),
                        );
                        return;
                      }

                      final ingredient = Ingredient(
                        name: materialName,
                        totalPaid: cost,
                        packageQty: packageAmount,
                        packageUnit: packageUnit,
                        usedQty: usedAmount,
                        usedUnit: usedUnit,
                        costInRecipe: _materialPrice(
                          cost,
                          packageAmount,
                          packageUnit,
                          usedAmount,
                          usedUnit,
                        ),
                        masterIngredientId: masterId,
                      );

                      // Cierra primero el diálogo.
                      Navigator.of(dialogContext).pop();

                      // Actualiza la lista tras cerrar el diálogo.
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;

                        setState(() {
                          if (editing) {
                            _ingredients[editIndex] = ingredient;
                          } else {
                            _ingredients.add(ingredient);
                          }
                        });
                      });
                    },
                    child: Text(
                      editing ? 'Guardar cambios' : 'Añadir material',
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      // CORRECCIÓN DEL ERROR:
      // no se destruyen los controladores mientras Flutter aún
      // está retirando los TextField del árbol de widgets.
      Future.delayed(const Duration(milliseconds: 400), () {
        nameController.dispose();
        paidController.dispose();
        packageQtyController.dispose();
        usedQtyController.dispose();
      });
    }
  }

  Future<void> _confirmRemoveMaterial(int index) async {
    if (index < 0 || index >= _ingredients.length) return;
    final materialName = _ingredients[index].name;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Quitar material'),
        content: Text('¿Quieres quitar "$materialName" de este cálculo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() {
      if (index < _ingredients.length) _ingredients.removeAt(index);
    });
  }

  Future<void> _saveProduct() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) return;

    if (_ingredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agrega al menos un material o insumo.')),
      );
      return;
    }

    if (_qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La cantidad debe ser mayor que cero.')),
      );
      return;
    }

    if (_sublimation && _machineUses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Agrega al menos una máquina de sublimación.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final master = await StorageService.loadMasterIngredients();
      final savedIngredients = <Ingredient>[];

      for (final ingredient in _ingredients) {
        var index = ingredient.masterIngredientId == null
            ? -1
            : master.indexWhere(
              (item) => item.id == ingredient.masterIngredientId,
        );

        if (index < 0) {
          index = master.indexWhere(
                (item) =>
            item.category == _type &&
                item.name.trim().toLowerCase() ==
                    ingredient.name.trim().toLowerCase(),
          );
        }

        final masterItem = MasterIngredient(
          id: index >= 0
              ? master[index].id
              : DateTime.now().microsecondsSinceEpoch.toString(),
          name: ingredient.name.trim(),
          totalPaid: ingredient.totalPaid,
          packageQty: ingredient.packageQty,
          packageUnit: ingredient.packageUnit,
          category: _type,
        );

        if (index >= 0) {
          master[index] = masterItem;
        } else {
          master.add(masterItem);
        }

        savedIngredients.add(
          Ingredient(
            name: ingredient.name,
            totalPaid: ingredient.totalPaid,
            packageQty: ingredient.packageQty,
            packageUnit: ingredient.packageUnit,
            usedQty: ingredient.usedQty,
            usedUnit: ingredient.usedUnit,
            costInRecipe: ingredient.costInRecipe,
            masterIngredientId: masterItem.id,
          ),
        );
      }

      await StorageService.saveMasterIngredients(master);

      final products = await StorageService.loadProducts();

      final averageWatts = _machineHours <= 0
          ? 0.0
          : _energyKwh * 1000 / _machineHours;

      final product = Product(
        id: _editing
            ? widget.productToEdit!.id
            : DateTime.now().microsecondsSinceEpoch.toString(),
        name: _name.text.trim(),
        portions: _qty,
        sellingPrice: _salePrice,
        ingredients: savedIngredients,
        createdAt: _editing ? widget.productToEdit!.createdAt : DateTime.now(),
        type: _type,
        indirectExpensesPercentage: _num(_indirect),
        hoursSpent: _num(_hours),
        hourlyRate: _num(_hourlyRate, 31.17),
        desiredMarginPercentage: _num(_margin),
        printerPowerWatts: _sublimation ? averageWatts : _num(_power, 150),
        machineHours: _sublimation ? _machineHours : _num(_hours),
        electricityRatePerKwh: _num(_electricityRate, 2.50),
        depreciationPerHour: _num(_depreciation),
        failurePercentage: _num(_failure),
      );

      final index = products.indexWhere((item) => item.id == product.id);

      if (index >= 0) {
        products[index] = product;
      } else {
        products.add(product);
      }

      await StorageService.saveProducts(products);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _editing ? 'Proyecto actualizado.' : 'Proyecto guardado.',
          ),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar el proyecto: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _field(
      String label,
      TextEditingController controller, {
        String? prefix,
        String? suffix,
        String? helper,
      }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefix,
        suffixText: suffix,
        helperText: helper,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        final raw = value?.trim() ?? '';
        if (raw.isEmpty) return null;

        final parsed = double.tryParse(raw.replaceAll(',', '.'));
        if (parsed == null) return 'Ingresa una cantidad válida';
        if (parsed < 0) return 'El valor no puede ser negativo';

        if (identical(controller, _margin) && parsed >= 100) {
          return 'El margen debe ser menor que 100%';
        }
        if (identical(controller, _failure) && parsed > 100) {
          return 'No puede superar el 100%';
        }
        return null;
      },
      onChanged: (_) {
        if (mounted) setState(() {});
      },
    );
  }

  Widget _section(String title, Widget child) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget _summary(String label, double value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            '\$${value.toStringAsFixed(2)}',
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _quantity.dispose();
    _indirect.dispose();
    _hours.dispose();
    _hourlyRate.dispose();
    _power.dispose();
    _electricityRate.dispose();
    _depreciation.dispose();
    _failure.dispose();
    _margin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Editar ${_type.label}' : 'Nuevo proyecto'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<ProductType>(
              key: ValueKey('activity-${_type.name}'),
              value: _type,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Actividad',
                border: OutlineInputBorder(),
              ),
              items: ProductType.values.map((type) {
                return DropdownMenuItem<ProductType>(
                  value: type,
                  child: Text(type.label),
                );
              }).toList(),
              onChanged: _editing
                  ? null
                  : (type) {
                if (type == null) return;

                setState(() {
                  _type = type;
                  _ingredients.clear();
                });
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Nombre del producto o proyecto',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Escribe un nombre'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _quantity,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Unidades producidas',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (value) =>
                    (int.tryParse(value ?? '') ?? 0) <= 0
                        ? 'Debe ser mayor que cero'
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _field(
                    'Precio de venta por unidad',
                    _price,
                    prefix: '\$ ',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _section(
              'Materiales e insumos',
              Column(
                children: [
                  if (_ingredients.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Aún no agregas materiales.'),
                    ),
                  ..._ingredients.asMap().entries.map((entry) {
                    final item = entry.value;

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.name),
                      subtitle: Text(
                        'Usas ${item.usedQty} ${item.usedUnit}; '
                            'comprado: ${item.packageQty} '
                            '${item.packageUnit} por '
                            '\$${item.totalPaid.toStringAsFixed(2)}',
                      ),
                      leading: CircleAvatar(
                        child: FittedBox(
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Text(
                              '\$${item.costInRecipe.toStringAsFixed(2)}',
                            ),
                          ),
                        ),
                      ),
                      trailing: Wrap(
                        children: [
                          IconButton(
                            tooltip: 'Editar material',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () =>
                                _addMaterial(editIndex: entry.key),
                          ),
                          IconButton(
                            tooltip: 'Eliminar material',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () =>
                                _confirmRemoveMaterial(entry.key),
                          ),
                        ],
                      ),
                    );
                  }),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonalIcon(
                      onPressed: () => _addMaterial(),
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar material'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_indirectCosts)
              _section(
                'Gastos indirectos',
                _field(
                  'Porcentaje sobre materiales',
                  _indirect,
                  suffix: '%',
                ),
              ),
            if (_labor) ...[
              const SizedBox(height: 12),
              _section(
                'Mano de obra',
                Column(
                  children: [
                    _field(
                      'Horas de trabajo manual',
                      _hours,
                      suffix: ' h',
                    ),
                    const SizedBox(height: 10),
                    _field('Costo por hora', _hourlyRate, prefix: '\$ '),
                  ],
                ),
              ),
            ],
            if (_sublimation) ...[
              const SizedBox(height: 12),
              _section(
                'Máquinas de sublimación',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Configura cada máquina una vez. Después '
                          'indica cuántos minutos se utiliza para '
                          'fabricar este producto.',
                    ),
                    const SizedBox(height: 10),
                    if (_machines.isEmpty)
                      const Text('Aún no has configurado máquinas.'),
                    ..._machineUses.asMap().entries.map((entry) {
                      final index = entry.key;
                      final use = entry.value;
                      final validMachine = _machines.any(
                            (m) => m.id == use.machineId,
                      );

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: DropdownButtonFormField<String>(
                                key: ValueKey(
                                  'machine-${use.machineId}-$index',
                                ),
                                value: validMachine
                                    ? use.machineId
                                    : null,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Máquina',
                                  border: OutlineInputBorder(),
                                ),
                                items: _machines.map((machine) {
                                  return DropdownMenuItem<String>(
                                    value: machine.id,
                                    child: Text(
                                      '${machine.name} '
                                          '(${machine.powerWatts.toStringAsFixed(0)} W)',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (id) {
                                  if (id == null) return;

                                  setState(() {
                                    _machineUses[index] = use.copyWith(
                                      machineId: id,
                                    );
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                key: ValueKey(
                                  'minutes-${use.machineId}-$index',
                                ),
                                initialValue: use.minutes.toString(),
                                keyboardType:
                                const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Minutos',
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (value) {
                                  final minutes =
                                      double.tryParse(
                                        value.replaceAll(',', '.'),
                                      ) ??
                                          0;

                                  setState(() {
                                    _machineUses[index] = use.copyWith(
                                      minutes: minutes < 0 ? 0 : minutes,
                                    );
                                  });
                                },
                              ),
                            ),
                            IconButton(
                              tooltip: 'Quitar máquina',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () {
                                setState(() {
                                  _machineUses.removeAt(index);
                                });
                              },
                            ),
                          ],
                        ),
                      );
                    }),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _addMachine,
                          icon: const Icon(Icons.add),
                          label: const Text('Configurar máquina'),
                        ),
                        if (_machines.isNotEmpty)
                          FilledButton.tonalIcon(
                            onPressed: () {
                              setState(() {
                                _machineUses.add(
                                  SublimationMachineUse(
                                    machineId: _machines.first.id,
                                    minutes: 5,
                                  ),
                                );
                              });
                            },
                            icon: const Icon(Icons.add_circle_outline),
                            label: const Text('Añadir al producto'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _field(
                      'Tarifa eléctrica',
                      _electricityRate,
                      prefix: '\$ ',
                      suffix: '/kWh',
                      helper: 'Usa el costo por kWh de tu recibo.',
                    ),
                    const SizedBox(height: 10),
                    _field(
                      'Depreciación y mantenimiento por hora de máquina',
                      _depreciation,
                      prefix: '\$ ',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Consumo estimado: '
                          '${_energyKwh.toStringAsFixed(4)} kWh',
                    ),
                    Text(
                      'Electricidad estimada: '
                          '\$${_electricityCost.toStringAsFixed(2)} MXN',
                    ),
                    Text(
                      'Depreciación estimada: '
                          '\$${_depreciationCost.toStringAsFixed(2)} MXN',
                    ),
                  ],
                ),
              ),
            ],
            if (_printing3d) ...[
              const SizedBox(height: 12),
              _section(
                'Costos de impresión 3D',
                Column(
                  children: [
                    _field(
                      'Potencia estimada de la impresora',
                      _power,
                      suffix: ' W',
                    ),
                    const SizedBox(height: 10),
                    _field(
                      'Tarifa eléctrica',
                      _electricityRate,
                      prefix: '\$ ',
                      suffix: '/kWh',
                    ),
                    const SizedBox(height: 10),
                    _field(
                      'Depreciación y mantenimiento por hora',
                      _depreciation,
                      prefix: '\$ ',
                    ),
                    const SizedBox(height: 10),
                    _field(
                      'Porcentaje de fallas o desperdicio',
                      _failure,
                      suffix: '%',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Electricidad estimada: '
                          '\$${_electricityCost.toStringAsFixed(2)}',
                    ),
                    Text(
                      'Depreciación estimada: '
                          '\$${_depreciationCost.toStringAsFixed(2)}',
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            _section(
              'Resumen de costos',
              Column(
                children: [
                  _summary('Materiales', _materialCost),
                  if (_indirectCosts)
                    _summary('Gastos indirectos', _indirectCost),
                  if (_labor) _summary('Mano de obra', _laborCost),
                  if (_sublimation || _printing3d) ...[
                    _summary('Electricidad', _electricityCost),
                    _summary(
                      'Depreciación / mantenimiento',
                      _depreciationCost,
                    ),
                  ],
                  if (_printing3d)
                    _summary('Fallas / desperdicio', _failureCost),
                  const Divider(),
                  _summary(
                    'Costo total del lote',
                    _totalCost,
                    color: Colors.green.shade800,
                  ),
                  _summary(
                    'Costo por unidad',
                    _unitCost,
                    color: Colors.blueGrey,
                  ),
                  _summary(
                    'Ganancia bruta por unidad',
                    _profit,
                    color: _profit >= 0 ? Colors.green : Colors.red,
                  ),
                  _summary(
                    'Margen actual',
                    _currentMargin,
                    color: _currentMargin >= 0
                        ? Colors.green
                        : Colors.red,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _section(
              'Precio sugerido',
              Column(
                children: [
                  _field('Margen deseado', _margin, suffix: '%'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Precio sugerido por unidad: '
                              '\$${_suggestedPrice.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _suggestedPrice > 0
                            ? () {
                          setState(() {
                            _price.text = _suggestedPrice
                                .toStringAsFixed(2);
                          });
                        }
                            : null,
                        child: const Text('Usar precio'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _saveProduct,
              icon: const Icon(Icons.save_outlined),
              label: Text(
                _saving
                    ? 'Guardando...'
                    : _editing
                    ? 'Guardar cambios'
                    : 'Guardar proyecto',
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SublimationMachine {
  final String id;
  final String name;
  final double powerWatts;

  const SublimationMachine({
    required this.id,
    required this.name,
    required this.powerWatts,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'powerWatts': powerWatts,
  };

  factory SublimationMachine.fromJson(Map<String, dynamic> json) {
    return SublimationMachine(
      id:
      json['id']?.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: json['name']?.toString() ?? 'Máquina',
      powerWatts: (json['powerWatts'] as num?)?.toDouble() ?? 0,
    );
  }
}

class SublimationMachineUse {
  final String machineId;
  final double minutes;

  const SublimationMachineUse({required this.machineId, required this.minutes});

  SublimationMachineUse copyWith({String? machineId, double? minutes}) {
    return SublimationMachineUse(
      machineId: machineId ?? this.machineId,
      minutes: minutes ?? this.minutes,
    );
  }
}
