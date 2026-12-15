import 'package:flutter/material.dart';

/// Barra de navegación compartida por las pantallas principales de Kosto.
class KostoBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const KostoBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const Color _greenDark = Color(0xFF40563A);
  static const Color _muted = Color(0xFF77796F);
  static const Color _line = Color(0xFFE6E2D8);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 5),
          child: Row(
            children: [
              _navItem(Icons.home_rounded, 'Inicio', 0),
              _navItem(Icons.add_circle_outline_rounded, 'Calcular', 1),
              _navItem(Icons.inventory_2_outlined, 'Productos', 2),
              _navItem(Icons.kitchen_outlined, 'Insumos', 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final selected = currentIndex == index;

    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? _greenDark : _muted,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? _greenDark : _muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
