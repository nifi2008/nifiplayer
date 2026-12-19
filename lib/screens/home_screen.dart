import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';

import '../core/format.dart';
import '../core/settings_controller.dart';
import '../services/library_service.dart';
import '../services/player_controller.dart';
import '../widgets/empty_state.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_tile.dart';
import 'player_screen.dart';

enum _LoadState { loading, ready, denied, failed }

/// فهرست آهنگ‌ها با جستجو، pull-to-refresh و نوار پخش پایین صفحه.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.settings, required this.player});

  final SettingsController settings;
  final PlayerController player;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final LibraryService _library = LibraryService();
  final TextEditingController _searchController = TextEditingController();

  _LoadState _state = _LoadState.loading;
  List<SongModel> _songs = const [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _setState(_LoadState state) {
    if (mounted) setState(() => _state = state);
  }

  Future<void> _load() async {
    if (_state != _LoadState.ready) _setState(_LoadState.loading);
    try {
      final granted = await _library.requestPermission();
      if (!granted) {
        _setState(_LoadState.denied);
        return;
      }
      final songs = await _library.loadSongs();
      if (!mounted) return;
      setState(() {
        _songs = songs;
        _state = _LoadState.ready;
      });
    } catch (_) {
      _setState(_LoadState.failed);
    }
  }

  List<SongModel> get _visibleSongs {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _songs;
    return _songs.where((s) {
      return s.title.toLowerCase().contains(q) ||
          (cleanTag(s.artist)?.toLowerCase().contains(q) ?? false) ||
          (cleanTag(s.album)?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<void> _play(SongModel song) async {
    await widget.player.playQueue(_visibleSongs, song);
    if (!mounted) return;

    final error = widget.player.error;
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    _openPlayer();
  }

  void _openPlayer() {
    Navigator.of(context).push(PlayerScreen.route(widget.player));
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: ListenableBuilder(
        listenable: widget.player,
        builder: (context, _) => RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar.large(
                title: const Text('کتابخانه'),
                actions: [
                  IconButton(
                    tooltip: 'تغییر تم',
                    onPressed: widget.settings.toggleTheme,
                    icon: Icon(isDark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded),
                  ),
                  IconButton(
                    tooltip: 'بروزرسانی',
                    onPressed: _load,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              if (_state == _LoadState.ready && _songs.isNotEmpty)
                SliverToBoxAdapter(child: _buildSearch()),
              ..._buildContent(),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: widget.player,
        builder: (context, _) {
          final song = widget.player.currentSong;
          if (song == null) return const SizedBox.shrink();
          return MiniPlayer(
            controller: widget.player,
            song: song,
            onOpen: _openPlayer,
          );
        },
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _query = v),
        decoration: InputDecoration(
          hintText: 'جستجوی آهنگ، خواننده یا آلبوم',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: _clearSearch,
                ),
        ),
      ),
    );
  }

  Widget _fill(Widget child) =>
      SliverFillRemaining(hasScrollBody: false, child: child);

  List<Widget> _buildContent() {
    switch (_state) {
      case _LoadState.loading:
        return [
          _fill(const Center(child: CircularProgressIndicator())),
        ];
      case _LoadState.denied:
        return [
          _fill(EmptyState(
            icon: Icons.lock_outline_rounded,
            title: 'دسترسی لازم است',
            message:
                'برای پیدا کردن آهنگ‌های گوشی، دسترسی به فایل‌های صوتی را فعال کنید.',
            actionLabel: 'دادن دسترسی',
            onAction: _load,
          )),
        ];
      case _LoadState.failed:
        return [
          _fill(EmptyState(
            icon: Icons.error_outline_rounded,
            title: 'خطا در خواندن فایل‌ها',
            message: 'لطفاً دوباره تلاش کنید.',
            actionLabel: 'تلاش مجدد',
            onAction: _load,
          )),
        ];
      case _LoadState.ready:
        if (_songs.isEmpty) {
          return [
            _fill(const EmptyState(
              icon: Icons.library_music_outlined,
              title: 'هیچ فایل صوتی پیدا نشد',
              message: 'فایل‌های موسیقی را به گوشی اضافه کنید و دوباره تلاش کنید.',
            )),
          ];
        }
        final visible = _visibleSongs;
        if (visible.isEmpty) {
          return [
            _fill(const EmptyState(
              icon: Icons.search_off_rounded,
              title: 'نتیجه‌ای یافت نشد',
            )),
          ];
        }
        final currentId = widget.player.currentSong?.id;
        final playing = widget.player.isPlaying;
        return [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: SliverList.builder(
              itemCount: visible.length,
              itemBuilder: (context, i) {
                final song = visible[i];
                final isCurrent = song.id == currentId;
                return SongTile(
                  song: song,
                  isCurrent: isCurrent,
                  isPlaying: isCurrent && playing,
                  onTap: () => _play(song),
                );
              },
            ),
          ),
        ];
    }
  }
}
