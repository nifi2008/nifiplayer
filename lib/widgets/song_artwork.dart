import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

/// کاور آهنگ از MediaStore؛ اگر کاوری نباشد یا id نباشد، placeholder نشان داده می‌شود.
class SongArtwork extends StatelessWidget {
  const SongArtwork({
    super.key,
    required this.songId,
    this.size = 52,
    this.radius = 14,
  });

  final int? songId;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = _ArtworkPlaceholder(size: size, radius: radius);
    final id = songId;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: id == null
          ? placeholder
          : QueryArtworkWidget(
              id: id,
              type: ArtworkType.AUDIO,
              artworkWidth: size,
              artworkHeight: size,
              nullArtworkWidget: placeholder,
            ),
    );
  }
}

class _ArtworkPlaceholder extends StatelessWidget {
  const _ArtworkPlaceholder({required this.size, required this.radius});

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cs.primary, cs.tertiary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(
        Icons.music_note_rounded,
        size: size * 0.45,
        color: cs.onPrimary,
      ),
    );
  }
}
