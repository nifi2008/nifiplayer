import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';

/// دسترسی و خواندن فایل‌های صوتی از MediaStore
class LibraryService {
  LibraryService({OnAudioQuery? query}) : _query = query ?? OnAudioQuery();

  final OnAudioQuery _query;

  Future<bool> requestPermission() async {
    if (await _query.permissionsRequest()) return true;
    if (await Permission.audio.request().isGranted) return true;
    return (await Permission.storage.request()).isGranted;
  }

  /// فقط آهنگ‌هایی که مسیر قابل پخش دارند برگردانده می‌شوند.
  Future<List<SongModel>> loadSongs() async {
    final songs = await _query.querySongs(
      sortType: SongSortType.TITLE,
      orderType: OrderType.ASC_OR_SMALLER,
      uriType: UriType.EXTERNAL,
      ignoreCase: true,
    );
    return songs.where((s) => s.uri != null).toList();
  }
}
