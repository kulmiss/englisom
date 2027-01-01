import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio.dart';
import '../../core/pictures.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/motion.dart';
import '../../data/media_cache.dart';

/// Answer tile with a tactile edge. Selected = primary soft + 2 px border.
/// It bounces when it turns out right and shakes when it is wrong.
class AnswerTile extends ConsumerStatefulWidget {
  const AnswerTile({
    super.key,
    required this.child,
    required this.onTap,
    this.selected = false,
    this.state = TileState.normal,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;
  final TileState state;
  final EdgeInsets padding;

  @override
  ConsumerState<AnswerTile> createState() => _AnswerTileState();
}

enum TileState { normal, correct, wrong, disabled }

class _AnswerTileState extends ConsumerState<AnswerTile> {
  bool _down = false;

  void _tap() {
    ref.read(audioProvider).effect(Sfx.tap);
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (
      Color bg,
      Color border,
      Color edge,
      double width,
    ) = switch (widget.state) {
      TileState.correct => (c.successSoft, c.success, c.success, 2.0),
      TileState.wrong => (c.redSoft, c.red, c.red, 2.0),
      TileState.disabled => (c.bg, c.border, c.border, 1.0),
      TileState.normal when widget.selected => (
        c.primarySoft,
        c.primary,
        c.primary,
        2.0,
      ),
      TileState.normal => (c.surface, c.border, c.border, 1.0),
    };
    const edgeH = 4.0;
    final pressed = _down && widget.onTap != null;
    final tile = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap == null ? null : _tap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        margin: EdgeInsets.only(top: pressed ? edgeH : 0),
        padding: EdgeInsets.only(bottom: pressed ? 0 : edgeH),
        decoration: BoxDecoration(
          color: edge,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: widget.padding,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border, width: width),
          ),
          child: widget.child,
        ),
      ),
    );
    return Nudge(
      kind: switch (widget.state) {
        TileState.correct => NudgeKind.bounce,
        TileState.wrong => NudgeKind.shake,
        _ => null,
      },
      child: tile,
    );
  }
}

/// Speaker button with the word ("Dhageyso").
class SpeakerChip extends StatelessWidget {
  const SpeakerChip({
    super.key,
    required this.text,
    required this.onTap,
    this.big = false,
  });

  final String text;
  final VoidCallback onTap;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
            boxShadow: [c.shadow],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.volume_up_rounded, color: c.primary, size: 26),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  text,
                  style: (big ? AppText.title : AppText.heading).copyWith(
                    color: c.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A word picture on a soft tile. Shows an empty tile when the asset
/// cannot be read (it never crashes a lesson).
class WordPicture extends StatelessWidget {
  const WordPicture({
    super.key,
    required this.asset,
    this.height = 90,
    this.tint,
  });
  final String asset;
  final double height;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Decode at the size shown, so low-end phones use little memory.
    final px = (height * MediaQuery.devicePixelRatioOf(context)).round();
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: tint ?? c.track,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: EdgeInsets.all(height * 0.06),
      alignment: Alignment.center,
      child: PictureImage(source: asset, cacheSize: px.clamp(48, 320)),
    );
  }
}

/// A word picture from the app ([source] is an asset path) or from the
/// admin panel ([source] is an https address). Never crashes: a picture
/// that cannot load (for example offline) is just left out.
class PictureImage extends ConsumerWidget {
  const PictureImage({super.key, required this.source, this.cacheSize});
  final String source;
  final int? cacheSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget none(BuildContext _, Object _, StackTrace? _) =>
        const SizedBox.shrink();
    final saved = isWebPicture(source)
        ? ref.watch(mediaCacheProvider)?.pathFor(source)
        : null;
    if (saved != null) {
      return Image.file(
        File(saved),
        cacheHeight: cacheSize,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: none,
      );
    }
    return isWebPicture(source)
        ? Image.network(
            source,
            cacheHeight: cacheSize,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: none,
          )
        : Image.asset(
            source,
            cacheHeight: cacheSize,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: none,
          );
  }
}
