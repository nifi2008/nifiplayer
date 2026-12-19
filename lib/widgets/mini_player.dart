import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../core/format.dart';
import '../services/player_controller.dart';
import 'song_artwork.dart';

/// نوار پایین صفحه وقتی آهنگی در حال پخش یا متوقف‌شده است.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({
    super.key,
    required this.controller,
    required this.song,
    required this.onOpen,
  });

  final PlayerController controller;
  final SongModel song;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Material(
      elevation: 8,
      color: cs.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: [
                SongArtwork(songId: song.id, size: 44, radius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        cleanTag(song.artist) ?? 'خواننده ناشناس',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'قبلی',
                  onPressed: controller.hasPrevious ? controller.previous : null,
                  icon: const Icon(Icons.skip_previous_rounded),
                ),
                IconButton.filledTonal(
                  tooltip: controller.isPlaying ? 'توقف' : 'پخش',
                  onPressed: controller.togglePlay,
                  icon: Icon(controller.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded),
                ),
                IconButton(
                  tooltip: 'بعدی',
                  onPressed: controller.hasNext ? controller.next : null,
                  icon: const Icon(Icons.skip_next_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
