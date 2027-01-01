import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audio.dart';

/// Plays [sound] once, when [child] comes on the screen.
class SoundOnShow extends ConsumerStatefulWidget {
  const SoundOnShow({super.key, required this.sound, required this.child});

  final Sfx sound;
  final Widget child;

  @override
  ConsumerState<SoundOnShow> createState() => _SoundOnShowState();
}

class _SoundOnShowState extends ConsumerState<SoundOnShow> {
  @override
  void initState() {
    super.initState();
    ref.read(audioProvider).effect(widget.sound);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
