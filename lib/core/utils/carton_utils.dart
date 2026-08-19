/// Pure-math helpers for the carton display/input layer.
///
/// The DB always stores total pieces in `stock_balances.quantity_units`.
/// `products.pieces_per_carton` (nullable) is only a UI convenience that
/// lets the stockroom think in cartons. Nothing here writes to the DB.

class CartonBreakdown {
  final int totalPieces;
  final int piecesPerCarton;
  final int fullCartons;
  final int loosePieces;

  CartonBreakdown({required this.totalPieces, required this.piecesPerCarton})
    : fullCartons = piecesPerCarton > 0 ? totalPieces ~/ piecesPerCarton : 0,
      loosePieces = piecesPerCarton > 0
          ? totalPieces % piecesPerCarton
          : totalPieces;

  /// "3 كرتونة + 12 قطعة" / "3 كرتونة" / "12 قطعة"
  String get formatted {
    if (fullCartons > 0 && loosePieces > 0) {
      return '$fullCartons كرتونة + $loosePieces قطعة';
    } else if (fullCartons > 0) {
      return '$fullCartons كرتونة';
    } else {
      return '$loosePieces قطعة';
    }
  }

  /// "3 كرتونة (72 قطعة) + 12 قطعة = 84 قطعة"
  String get formattedDetailed {
    if (fullCartons > 0 && loosePieces > 0) {
      return '$fullCartons كرتونة (${fullCartons * piecesPerCarton} قطعة) '
          '+ $loosePieces قطعة = $totalPieces قطعة';
    } else if (fullCartons > 0) {
      return '$fullCartons كرتونة ($totalPieces قطعة)';
    } else {
      return '$totalPieces قطعة';
    }
  }
}

/// True when [piecesPerCarton] actually warrants carton UI.
/// NULL or ≤ 1 → treat as a plain piece product (no carton concept).
bool hasCartonConcept(int? piecesPerCarton) =>
    piecesPerCarton != null && piecesPerCarton > 1;

/// Convert cartons + loose pieces input to total pieces.
int cartonInputToTotalPieces(
  int cartons,
  int loosePieces,
  int piecesPerCarton,
) {
  return (cartons * piecesPerCarton) + loosePieces;
}

/// Carton cost = pieces_per_carton × cost_per_piece (piastres).
int cartonCost(int piecesPerCarton, int costPerPiecePiastres) {
  return piecesPerCarton * costPerPiecePiastres;
}

/// "480.00 ج.م/كرتونة (48 × 10.00)"
String formatCartonCost(int piecesPerCarton, int costPerPiecePiastres) {
  final total = cartonCost(piecesPerCarton, costPerPiecePiastres);
  return '${(total / 100).toStringAsFixed(2)} ج.م/كرتونة '
      '($piecesPerCarton × ${(costPerPiecePiastres / 100).toStringAsFixed(2)})';
}

/// Convenience: format a total-pieces value either as a carton breakdown
/// (when the product has a carton concept) or as plain pieces.
String formatStockQty(int totalPieces, int? piecesPerCarton) {
  if (hasCartonConcept(piecesPerCarton)) {
    return CartonBreakdown(
      totalPieces: totalPieces,
      piecesPerCarton: piecesPerCarton!,
    ).formatted;
  }
  return '$totalPieces قطعة';
}
