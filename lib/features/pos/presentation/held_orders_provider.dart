import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pos_notifier.dart';

/// A suspended (held) order kept in memory for the current session.
class HeldOrder {
  final int id;
  final List<CartItem> items;
  final DateTime createdAt;
  final int total;

  const HeldOrder({
    required this.id,
    required this.items,
    required this.createdAt,
    required this.total,
  });

  int get itemCount => items.length;
}

class HeldOrdersNotifier extends StateNotifier<List<HeldOrder>> {
  HeldOrdersNotifier() : super(const []);

  /// Suspend a cart snapshot. Returns the created order id.
  int hold(List<CartItem> items, int total) {
    final id = DateTime.now().millisecondsSinceEpoch;
    // Deep-copy the cart items so later edits to the live cart don't mutate
    // the held snapshot.
    final snapshot = items
        .map(
          (i) => CartItem(
            product: i.product,
            qtyUnits: i.qtyUnits,
            qtyGrams: i.qtyGrams,
          ),
        )
        .toList();
    state = [
      HeldOrder(
        id: id,
        items: snapshot,
        createdAt: DateTime.now(),
        total: total,
      ),
      ...state,
    ];
    return id;
  }

  void remove(int id) {
    state = state.where((o) => o.id != id).toList();
  }
}

final heldOrdersProvider =
    StateNotifierProvider<HeldOrdersNotifier, List<HeldOrder>>(
      (ref) => HeldOrdersNotifier(),
    );
