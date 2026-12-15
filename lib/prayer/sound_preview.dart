import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/native.dart';

/// زرار «اسمع» صغير لصوت من أصوات التطبيق (أو الصوت اللي المستخدم رفعه).
/// بيرجع لوحده لـ«اسمع» لما الصوت يخلص، وبيوقف الصوت لو الشاشة اتقفلت.
class SoundPreviewButton extends StatefulWidget {
  final String raw;
  final bool small;

  const SoundPreviewButton({super.key, required this.raw, this.small = false});

  @override
  State<SoundPreviewButton> createState() => _SoundPreviewButtonState();
}

class _SoundPreviewButtonState extends State<SoundPreviewButton> {
  bool _playing = false;
  Timer? _done;

  @override
  void dispose() {
    _done?.cancel();
    if (_playing) KashefNative.stopAdhanPreview();
    super.dispose();
  }

  Future<void> _toggle() async {
    _done?.cancel();
    if (_playing) {
      setState(() => _playing = false);
      await KashefNative.stopAdhanPreview();
      return;
    }
    setState(() => _playing = true);
    final ms = await KashefNative.previewAdhan(widget.raw);
    if (!mounted) return;
    if (ms == null) {
      setState(() => _playing = false);
      return;
    }
    _done = Timer(Duration(milliseconds: ms), () {
      if (mounted) setState(() => _playing = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final icon = Icon(_playing ? Icons.stop_rounded : Icons.play_arrow_rounded, size: widget.small ? 20 : null);
    return IconButton.filledTonal(
      tooltip: S.t(_playing ? 'voice_stop' : 'voice_listen'),
      visualDensity: widget.small ? VisualDensity.compact : null,
      onPressed: _toggle,
      icon: icon,
    );
  }
}
