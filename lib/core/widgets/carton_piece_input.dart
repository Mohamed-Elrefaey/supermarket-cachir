import 'package:flutter/material.dart';

import 'package:pos_supermarket/core/theme/velocity_theme.dart';
import 'package:pos_supermarket/core/utils/carton_utils.dart';

/// Cartons + loose-pieces stepper input. Reports the resolved TOTAL PIECES
/// via [onTotalPiecesChanged] — callers never deal with cartons directly.
///
/// Used by goods receiving, transfer, stocktake, and the smart-scan dialog.
class CartonPieceInput extends StatefulWidget {
  final int piecesPerCarton;

  /// Upper limit in total pieces. The steppers won't let the combined total
  /// exceed this. Pass a very large number for "no limit" (e.g. receiving).
  final int maxTotalPieces;

  final int initialCartons;
  final int initialLoosePieces;

  /// Fires with the resolved TOTAL PIECES whenever either stepper changes.
  final ValueChanged<int> onTotalPiecesChanged;

  const CartonPieceInput({
    super.key,
    required this.piecesPerCarton,
    required this.maxTotalPieces,
    required this.onTotalPiecesChanged,
    this.initialCartons = 0,
    this.initialLoosePieces = 0,
  });

  @override
  State<CartonPieceInput> createState() => _CartonPieceInputState();
}

class _CartonPieceInputState extends State<CartonPieceInput> {
  late int _cartons;
  late int _loose;

  @override
  void initState() {
    super.initState();
    _cartons = widget.initialCartons;
    _loose = widget.initialLoosePieces;
  }

  int get _total =>
      cartonInputToTotalPieces(_cartons, _loose, widget.piecesPerCarton);

  void _emit() => widget.onTotalPiecesChanged(_total);

  void _setCartons(int v) {
    if (v < 0) return;
    // Don't let the combined total exceed the cap.
    final candidate = cartonInputToTotalPieces(
      v,
      _loose,
      widget.piecesPerCarton,
    );
    if (candidate > widget.maxTotalPieces) return;
    setState(() => _cartons = v);
    _emit();
  }

  void _setLoose(int v) {
    if (v < 0) return;
    final candidate = cartonInputToTotalPieces(
      _cartons,
      v,
      widget.piecesPerCarton,
    );
    if (candidate > widget.maxTotalPieces) return;
    setState(() => _loose = v);
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _StepperRow(
          icon: Icons.inventory_2_outlined,
          label: 'كراتين',
          value: _cartons,
          onDec: () => _setCartons(_cartons - 1),
          onInc: () => _setCartons(_cartons + 1),
        ),
        const SizedBox(height: 10),
        _StepperRow(
          icon: Icons.numbers,
          label: 'قطع فردية إضافية',
          value: _loose,
          onDec: () => _setLoose(_loose - 1),
          onInc: () => _setLoose(_loose + 1),
        ),
        const SizedBox(height: 10),
        Divider(height: 1, color: VelocityColors.outlineVariant),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: VelocityColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$_cartons × ${widget.piecesPerCarton}'
            '${_loose > 0 ? ' + $_loose' : ''} = $_total قطعة',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ),
      ],
    );
  }
}

class _StepperRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final VoidCallback onDec;
  final VoidCallback onInc;

  const _StepperRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onDec,
    required this.onInc,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: VelocityColors.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ),
        _SqBtn(icon: Icons.remove, onTap: onDec),
        SizedBox(
          width: 48,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              fontFamily: 'NotoSansArabic',
            ),
          ),
        ),
        _SqBtn(icon: Icons.add, onTap: onInc),
      ],
    );
  }
}

class _SqBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _SqBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: VelocityColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: VelocityColors.outlineVariant),
          ),
          child: Icon(icon, size: 18, color: VelocityColors.onSurface),
        ),
      ),
    );
  }
}
