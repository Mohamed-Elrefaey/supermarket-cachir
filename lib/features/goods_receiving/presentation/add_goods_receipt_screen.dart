import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'goods_receiving_body.dart';

/// Owner entry point: full-screen route at `/goods-receiving/add`.
/// Thin wrapper around the shared `GoodsReceivingBody` — kept so that the
/// goods-receipt-list and inventory-dashboard screens can keep navigating
/// here via `context.push(...)` unchanged.
class AddGoodsReceiptScreen extends ConsumerWidget {
  const AddGoodsReceiptScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('إذن استلام جديد')),
      body: const GoodsReceivingBody(),
    );
  }
}
