import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:easy_bake_mobile/l10n/app_localizations.dart';

import '../../../domain/models/recipe_model.dart';
import 'recipe_share_card.dart';

/// Renders [RecipeShareCard] off-screen in an [OverlayEntry], writes it to a
/// temporary PNG file, and opens the device's native share sheet.
Future<void> shareRecipeAsImage(
  BuildContext context, {
  required RecipeModel recipe,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final renderBox = context.findRenderObject() as RenderBox?;
  final shareOrigin = (renderBox != null && renderBox.hasSize)
      ? (renderBox.localToGlobal(Offset.zero) & renderBox.size)
      : null;

  try {
    final pngBytes = await _exportRecipeCardPng(context, recipe: recipe);
    final tempDir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${tempDir.path}/easybake_recipe_$timestamp.png');
    await file.writeAsBytes(pngBytes, flush: true);

    if (!context.mounted) {
      return;
    }

    final localeCode = Localizations.localeOf(context).languageCode;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: l10n.shareRecipeDefaultText(recipe.localizedTitle(localeCode)),
        sharePositionOrigin: shareOrigin,
      ),
    );
  } catch (_) {
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.shareRecipeErrorMessage)),
    );
  }
}

Future<Uint8List> _exportRecipeCardPng(
  BuildContext context, {
  required RecipeModel recipe,
}) async {
  final trimmedUrl = recipe.imageUrl?.trim() ?? '';
  if (hasCustomRecipeImage(trimmedUrl)) {
    final isNetwork =
        trimmedUrl.startsWith('http://') || trimmedUrl.startsWith('https://');
    try {
      final provider = isNetwork
          ? NetworkImage(trimmedUrl) as ImageProvider
          : AssetImage(trimmedUrl);
      await precacheImage(provider, context).timeout(
        const Duration(seconds: 5),
      );
    } catch (_) {
      // Proceed even if the image fails or times out.
    }
  }

  if (!context.mounted) {
    throw StateError('Context unmounted before rendering recipe image.');
  }

  final textDirection = Directionality.of(context);
  final boundaryKey = GlobalKey();
  final overlay = Overlay.of(context, rootOverlay: true);
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      left: -10000,
      top: 0,
      child: Directionality(
        textDirection: textDirection,
        child: Material(
          type: MaterialType.transparency,
          child: RepaintBoundary(
            key: boundaryKey,
            child: RecipeShareCard(recipe: recipe),
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry);
  try {
    SchedulerBinding.instance.ensureVisualUpdate();
    await WidgetsBinding.instance.endOfFrame;

    var renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is RenderRepaintBoundary && renderObject.debugNeedsPaint) {
      SchedulerBinding.instance.ensureVisualUpdate();
      await WidgetsBinding.instance.endOfFrame;
      renderObject = boundaryKey.currentContext?.findRenderObject();
    }

    if (renderObject is! RenderRepaintBoundary) {
      throw StateError('Could not find RenderRepaintBoundary for recipe card.');
    }

    final ui.Image image = await renderObject.toImage(pixelRatio: 3.0);
    try {
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) {
        throw StateError('Failed to encode recipe card image to PNG.');
      }
      return byteData.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    entry.remove();
  }
}
