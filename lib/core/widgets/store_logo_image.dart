import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:pos_supermarket/features/settings/presentation/settings_notifier.dart';

/// Displays the store logo chosen in Settings (a file path). Falls back to the
/// bundled `assets/logo.png` when no custom logo is set. Because it watches the
/// settings, every place that uses it (POS watermarks, empty-cart art, etc.)
/// updates instantly when the owner changes the logo.
class StoreLogoImage extends ConsumerWidget {
  final double? width;
  final double? height;
  final BoxFit fit;

  const StoreLogoImage({
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = ref.watch(settingsProvider).storeLogo;
    if (path.isNotEmpty && File(path).existsSync()) {
      return Image.file(
        File(path),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _asset(),
      );
    }
    return _asset();
  }

  Widget _asset() => Image.asset(
    'assets/logo.png',
    width: width,
    height: height,
    fit: fit,
    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
  );
}
