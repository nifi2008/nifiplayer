import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';

/// وضعیت پخش را نگه می‌دارد و بین همه‌ی صفحات مشترک است.
/// منبع حقیقت برای "آهنگ فعلی" همین کلاس است تا ایندکس‌ها هیچ‌وقت
/// با فهرست پخش ناهمخوان نشوند.
class PlayerController extends ChangeNotifier {
  PlayerController() {
    _subscriptions.addAll([
      _player.currentIndexStream.listen((_) => notifyListeners()),
      _player.playerStateStream.listen((_) => notifyListeners()),
      _player.shuffleModeEnabledStream.listen((_) => notifyListeners()),
      _player.loopModeStream.listen((_) => notifyListeners()),
    ]);
  }

  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  List<SongModel> _queue = const [];
  String? _error;

  AudioPlayer get player => _player;
  List<SongModel> get queue => _queue;
  String? get error => _error;
  bool get isPlaying => _player.playing;
  bool get hasNext => _player.hasNext;
  bool get hasPrevious => _player.hasPrevious;
  bool get isShuffle => _player.shuffleModeEnabled;
  LoopMode get loopMode => _player.loopMode;

  SongModel? get currentSong {
    final i = _player.currentIndex;
    if (i == null || i < 0 || i >= _queue.length) return null;
    return _queue[i];
  }

  /// [songs] فهرست فعلی نمایش است و [start] آهنگی است که کاربر زده.
  Future<void> playQueue(List<SongModel> songs, SongModel start) async {
    final playable = songs.where((s) => s.uri != null).toList();
    final index = playable.indexWhere((s) => s.id == start.id);
    if (index == -1) return;

    _queue = playable;
    _error = null;
    try {
      await _player.setAudioSource(
        ConcatenatingAudioSource(
          children: [
            for (final s in playable) AudioSource.uri(Uri.parse(s.uri!)),
          ],
        ),
        initialIndex: index,
      );
      // await نمی‌کنیم: Future این متد تا پایان پخش کامل کار نمی‌کند.
      _player.play();
    } catch (_) {
      _error = 'پخش این فایل ممکن نیست.';
    }
    notifyListeners();
  }

  Future<void> togglePlay() =>
      _player.playing ? _player.pause() : _player.play();

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> next() => _player.seekToNext();

  Future<void> previous() => _player.seekToPrevious();

  Future<void> toggleShuffle() =>
      _player.setShuffleModeEnabled(!_player.shuffleModeEnabled);

  Future<void> cycleLoop() {
    final next = switch (_player.loopMode) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    return _player.setLoopMode(next);
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }
}
