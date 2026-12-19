import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../core/format.dart';
import '../services/player_controller.dart';
import '../widgets/song_artwork.dart';

/// صفحه‌ی کامل پخش
class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key, required this.controller});

  final PlayerController controller;

  static Route<void> route(PlayerController controller) =>
      MaterialPageRoute<void>(
        builder: (_) => PlayerScreen(controller: controller),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final artSize = (MediaQuery.sizeOf(context).shortestSide * 0.72)
        .clamp(200.0, 320.0)
        .toDouble();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('در حال پخش'),
      ),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              cs.primaryContainer.withValues(alpha: 0.7),
              cs.surface,
            ],
          ),
        ),
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final song = controller.currentSong;
            return SafeArea(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    SongArtwork(
                      songId: song?.id,
                      size: artSize,
                      radius: 32,
                    ),
                    const SizedBox(height: 32),
                    Text(
                      song?.title ?? 'آهنگی انتخاب نشده',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cleanTag(song?.artist) ?? 'خواننده ناشناس',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge
                          ?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 24),
                    _ProgressBar(player: controller.player),
                    const SizedBox(height: 8),
                    _Controls(controller: controller),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// نوار پیشرفت. هنگام کشیدن، موقعیت استریم نادیده گرفته می‌شود تا نپرد.
class _ProgressBar extends StatefulWidget {
  const _ProgressBar({required this.player});

  final AudioPlayer player;

  @override
  State<_ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<_ProgressBar> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration?>(
      stream: widget.player.durationStream,
      builder: (context, durationSnap) {
        final total = (durationSnap.data?.inMilliseconds ?? 0).toDouble();
        return StreamBuilder<Duration>(
          stream: widget.player.positionStream,
          builder: (context, positionSnap) {
            final position =
                (positionSnap.data?.inMilliseconds ?? 0).toDouble();
            final max = total > 0 ? total : 1.0;
            final value = (_dragValue ?? position).clamp(0.0, max).toDouble();

            return Column(
              children: [
                Slider(
                  value: value,
                  max: max,
                  onChanged: total > 0
                      ? (v) => setState(() => _dragValue = v)
                      : null,
                  onChangeEnd: (v) {
                    widget.player.seek(Duration(milliseconds: v.round()));
                    setState(() => _dragValue = null);
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(formatDuration(
                        Duration(milliseconds: value.round()))),
                    Text(formatDuration(
                        Duration(milliseconds: total.round()))),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.controller});

  final PlayerController controller;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final loop = controller.loopMode;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: 'پخش تصادفی',
          onPressed: controller.toggleShuffle,
          icon: Icon(
            Icons.shuffle_rounded,
            color: controller.isShuffle ? cs.primary : null,
          ),
        ),
        IconButton(
          iconSize: 36,
          tooltip: 'قبلی',
          onPressed: controller.hasPrevious ? controller.previous : null,
          icon: const Icon(Icons.skip_previous_rounded),
        ),
        SizedBox(
          width: 76,
          height: 76,
          child: IconButton.filled(
            iconSize: 40,
            tooltip: controller.isPlaying ? 'توقف' : 'پخش',
            onPressed: controller.togglePlay,
            icon: Icon(controller.isPlaying
                ? Icons.pause_rounded
                : Icons.play_arrow_rounded),
          ),
        ),
        IconButton(
          iconSize: 36,
          tooltip: 'بعدی',
          onPressed: controller.hasNext ? controller.next : null,
          icon: const Icon(Icons.skip_next_rounded),
        ),
        IconButton(
          tooltip: 'تکرار',
          onPressed: controller.cycleLoop,
          icon: Icon(
            loop == LoopMode.one
                ? Icons.repeat_one_rounded
                : Icons.repeat_rounded,
            color: loop == LoopMode.off ? null : cs.primary,
          ),
        ),
      ],
    );
  }
}
