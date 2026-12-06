import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.nifi.nifiplayer.audio',
    androidNotificationChannelName: 'پخش موسیقی NifiPlayer',
    androidNotificationChannelDescription: 'کنترل پخش موسیقی',
    androidNotificationOngoing: true,
    androidStopForegroundOnPause: false,
  );
  runApp(const NifiPlayerApp());
}

const _ink = Color(0xFF090B14);
const _panel = Color(0xFF151A2B);
const _violet = Color(0xFF9B7BFF);
const _cyan = Color(0xFF63D9E8);

enum PlayerTheme { midnight, ocean, glass, light }

class NifiPlayerApp extends StatefulWidget {
  const NifiPlayerApp({super.key});

  @override
  State<NifiPlayerApp> createState() => _NifiPlayerAppState();
}

class _NifiPlayerAppState extends State<NifiPlayerApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  PlayerTheme _theme = PlayerTheme.midnight;
  String _language = 'fa';
  bool _settingsLoaded = false;

  @override
  void initState() {
    super.initState();
    _restoreSettings();
  }

  Future<void> _restoreSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeName = prefs.getString('player_theme') ?? 'midnight';
      final language = prefs.getString('player_language') ?? 'fa';
      if (!mounted) return;
      setState(() {
        _theme = PlayerTheme.values.firstWhere(
          (item) => item.name == themeName,
          orElse: () => PlayerTheme.midnight,
        );
        _language = ['fa', 'en', 'tr', 'ar'].contains(language) ? language : 'fa';
        _settingsLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _settingsLoaded = true);
    }
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('player_theme', _theme.name);
    await prefs.setString('player_language', _language);
  }

  ThemeData _makeTheme(Brightness brightness) {
    final seed = switch (_theme) {
      PlayerTheme.ocean => const Color(0xFF16B8C8),
      PlayerTheme.glass => const Color(0xFF9B7BFF),
      PlayerTheme.light => const Color(0xFF6750A4),
      PlayerTheme.midnight => _violet,
    };
    final dark = brightness == Brightness.dark;
    final surface = switch (_theme) {
      PlayerTheme.ocean => const Color(0xFF102631),
      PlayerTheme.glass => const Color(0xAA20243A),
      PlayerTheme.light => const Color(0xFFF2EFF9),
      PlayerTheme.midnight => _panel,
    };
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: dark ? const Color(0xFF090B14) : const Color(0xFFF7F5FC),
      colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: brightness, surface: surface),
      cardTheme: CardThemeData(
        color: _theme == PlayerTheme.glass
            ? surface.withValues(alpha: .72)
            : surface,
        elevation: _theme == PlayerTheme.glass ? 0 : 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: dark ? Colors.white.withValues(alpha: .10) : Colors.black.withValues(alpha: .06),
          ),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: seed,
        inactiveTrackColor: dark ? Colors.white12 : Colors.black12,
        thumbColor: dark ? Colors.white : seed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _makeTheme(_theme == PlayerTheme.light ? Brightness.light : Brightness.dark);
    final light = _makeTheme(Brightness.light);
    return MaterialApp(
      title: 'NifiPlayer',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      themeMode: _theme == PlayerTheme.light ? ThemeMode.light : ThemeMode.dark,
      theme: light,
      darkTheme: theme,
      home: HomeScreen(
        isDark: _theme != PlayerTheme.light,
        onToggleTheme: () {
          setState(() => _theme = _theme == PlayerTheme.light ? PlayerTheme.midnight : PlayerTheme.light);
          _saveSettings();
        },
        theme: _theme,
        language: _language,
        onOpenSettings: () async {
          final result = await _navigatorKey.currentState?.push<({PlayerTheme theme, String language})>(
            MaterialPageRoute(
              builder: (_) => SettingsScreen(theme: _theme, language: _language),
            ),
          );
          if (result != null && mounted) {
            setState(() {
              _theme = result.theme;
              _language = result.language;
            });
            await _saveSettings();
          }
        },
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  final PlayerTheme theme;
  final String language;
  const SettingsScreen({super.key, required this.theme, required this.language});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late PlayerTheme _theme = widget.theme;
  late String _language = widget.language;

  String get _settingsTitle => switch (_language) {
    'en' => 'Settings', 'tr' => 'Ayarlar', 'ar' => 'الإعدادات', _ => 'تنظیمات'
  };

  @override
  Widget build(BuildContext context) {
    final labels = {
      PlayerTheme.midnight: _language == 'en' ? 'Midnight' : _language == 'tr' ? 'Gece' : _language == 'ar' ? 'منتصف الليل' : 'نیمه‌شب',
      PlayerTheme.ocean: _language == 'en' ? 'Ocean' : _language == 'tr' ? 'Okyanus' : _language == 'ar' ? 'المحيط' : 'اقیانوسی',
      PlayerTheme.glass: _language == 'en' ? 'Glass' : _language == 'tr' ? 'Cam' : _language == 'ar' ? 'زجاجي' : 'شیشه‌ای',
      PlayerTheme.light: _language == 'en' ? 'Light' : _language == 'tr' ? 'Açık' : _language == 'ar' ? 'فاتح' : 'روشن',
    };
    final langNames = {'fa':'فارسی','en':'English','tr':'Türkçe','ar':'العربية'};
    return Directionality(
      textDirection: _language == 'en' || _language == 'tr' ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(_settingsTitle)),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(_language == 'en' ? 'Appearance' : _language == 'tr' ? 'Görünüm' : _language == 'ar' ? 'المظهر' : 'ظاهر برنامه',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...PlayerTheme.values.map((theme) => Card(
              child: RadioListTile<PlayerTheme>(
                value: theme,
                groupValue: _theme,
                onChanged: (value) => setState(() => _theme = value!),
                title: Text(labels[theme]!),
                secondary: Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    gradient: LinearGradient(colors: switch (theme) {
                      PlayerTheme.midnight => [const Color(0xFF090B14), _violet],
                      PlayerTheme.ocean => [const Color(0xFF102631), const Color(0xFF16B8C8)],
                      PlayerTheme.glass => [const Color(0xFF33314F), const Color(0xAA9B7BFF)],
                      PlayerTheme.light => [Colors.white, const Color(0xFFB9A7E8)],
                    }),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Icon(theme == PlayerTheme.glass ? Icons.blur_on_rounded : Icons.palette_rounded, color: Colors.white),
                ),
              ),
            )),
            const SizedBox(height: 24),
            Text(_language == 'en' ? 'Language' : _language == 'tr' ? 'Dil' : _language == 'ar' ? 'اللغة' : 'زبان',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: langNames.entries.map((entry) => RadioListTile<String>(
                  value: entry.key,
                  groupValue: _language,
                  onChanged: (value) => setState(() => _language = value!),
                  title: Text(entry.value),
                )).toList(),
              ),
            ),
            const SizedBox(height: 26),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, (theme: _theme, language: _language)),
              icon: const Icon(Icons.check_rounded),
              label: Text(_language == 'en' ? 'Apply settings' : _language == 'tr' ? 'Uygula' : _language == 'ar' ? 'تطبيق' : 'اعمال تنظیمات'),
            ),
          ],
        ),
      ),
    );
  }
}

String formatDuration(int milliseconds) {
  final duration = Duration(milliseconds: milliseconds < 0 ? 0 : milliseconds);
  return '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';
}

class HomeScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback onToggleTheme;
  final PlayerTheme theme;
  final String language;
  final VoidCallback onOpenSettings;

  const HomeScreen({
    super.key,
    required this.isDark,
    required this.onToggleTheme,
    required this.theme,
    required this.language,
    required this.onOpenSettings,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final OnAudioQuery _audioQuery = OnAudioQuery();
  final AudioPlayer _player = AudioPlayer();
  final TextEditingController _search = TextEditingController();
  List<SongModel> _songs = [];
  final Set<int> _favorites = {};
  bool _loading = true;
  bool _permissionDenied = false;
  bool _favoritesOnly = false;
  bool _hasStarted = false;
  String _sortMode = 'title';
  bool _ascending = true;

  List<SongModel> get _playableSongs {
    final songs = _songs.where((song) => song.uri != null).toList();
    songs.sort((a, b) {
      int result;
      switch (_sortMode) {
        case 'artist':
          result = (a.artist ?? '').toLowerCase().compareTo((b.artist ?? '').toLowerCase());
          break;
        case 'duration':
          result = (a.duration ?? 0).compareTo(b.duration ?? 0);
          break;
        case 'path':
          result = a.data.toLowerCase().compareTo(b.data.toLowerCase());
          break;
        case 'dateAdded':
          result = (a.dateAdded ?? 0).compareTo(b.dateAdded ?? 0);
          break;
        default:
          result = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
      return _ascending ? result : -result;
    });
    return songs;
  }

  @override
  void initState() {
    super.initState();
    _loadSongs();
    _requestNotificationPermission();
  }

  Future<void> _requestNotificationPermission() async {
    try {
      final status = await Permission.notification.status;
      if (status.isDenied) {
        await Permission.notification.request();
      }
    } catch (_) {
      // Notification permission is not available on every Android version.
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadSongs() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _permissionDenied = false;
      });
    }
    try {
      var granted = await _audioQuery.permissionsRequest();
      if (!granted) {
        granted = await Permission.audio.request().isGranted;
      }
      if (!granted) {
        granted = await Permission.storage.request().isGranted;
      }
      if (!granted) {
        if (mounted) {
          setState(() {
            _loading = false;
            _permissionDenied = true;
          });
        }
        return;
      }
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.TITLE,
        orderType: OrderType.ASC_OR_SMALLER,
        uriType: UriType.EXTERNAL,
        ignoreCase: true,
      );
      if (!mounted) return;
      setState(() {
        _songs = songs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _permissionDenied = true;
      });
    }
  }

  Future<void> _playSong(SongModel song) async {
    final songs = _playableSongs;
    final index = songs.indexWhere((item) => item.id == song.id);
    if (index < 0) return;
    try {
      final source = ConcatenatingAudioSource(
        children: songs.map((item) => AudioSource.uri(
          Uri.parse(item.uri!),
          tag: MediaItem(
            id: item.id.toString(),
            title: item.title,
            artist: item.artist == null || item.artist == '<unknown>'
                ? 'هنرمند ناشناس'
                : item.artist!,
            album: item.album ?? 'بدون آلبوم',
          ),
        )).toList(),
      );
      await _player.setAudioSource(source, initialIndex: index);
      if (!mounted) return;
      setState(() => _hasStarted = true);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PlayerScreen(
            player: _player,
            songs: songs,
            favorites: _favorites,
            onToggleFavorite: _toggleFavorite,
          ),
        ),
      );
      // AudioPlayer.play() completes when playback ends; don't await it
      // before navigating to the player screen.
      unawaited(_player.play());
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('پخش این آهنگ ممکن نیست: $error')),
      );
    }
  }

  void _toggleFavorite(int id) {
    setState(() {
      if (!_favorites.add(id)) _favorites.remove(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _songs.where((song) {
      final matchesSearch = song.title.toLowerCase().contains(
            _search.text.trim().toLowerCase(),
          ) ||
          (song.artist ?? '').toLowerCase().contains(
                _search.text.trim().toLowerCase(),
              );
      return matchesSearch &&
          (!_favoritesOnly || _favorites.contains(song.id));
    }).toList();
    filtered.sort((a, b) {
      int result;
      switch (_sortMode) {
        case 'artist':
          result = (a.artist ?? '').toLowerCase().compareTo((b.artist ?? '').toLowerCase());
          break;
        case 'duration':
          result = (a.duration ?? 0).compareTo(b.duration ?? 0);
          break;
        case 'path':
          result = a.data.toLowerCase().compareTo(b.data.toLowerCase());
          break;
        case 'dateAdded':
          result = (a.dateAdded ?? 0).compareTo(b.dateAdded ?? 0);
          break;
        default:
          result = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
      return _ascending ? result : -result;
    });

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _loadSongs,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _buildHeader()),
                SliverToBoxAdapter(child: _buildSearch()),
                SliverToBoxAdapter(child: _buildSectionHeader(filtered.length)),
                if (_loading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_permissionDenied)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _emptyState(
                      Icons.folder_off_rounded,
                      'اجازه دسترسی لازم است',
                      'برای نمایش آهنگ‌های گوشی، دسترسی فایل‌های صوتی را فعال کن.',
                      'دادن دسترسی',
                      _loadSongs,
                    ),
                  )
                else if (filtered.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _emptyState(
                      Icons.music_off_rounded,
                      _songs.isEmpty ? 'هنوز آهنگی پیدا نشد' : 'نتیجه‌ای پیدا نشد',
                      _songs.isEmpty
                          ? 'آهنگ‌های ذخیره‌شده در گوشی بعد از اسکن اینجا نمایش داده می‌شوند.'
                          : 'عبارت جست‌وجو یا فیلتر علاقه‌مندی‌ها را تغییر بده.',
                      'اسکن دوباره',
                      _loadSongs,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _songTile(filtered[index]),
                        childCount: filtered.length,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: _hasStarted ? _miniPlayer() : null,
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              gradient: const LinearGradient(
                colors: [_violet, _cyan],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              boxShadow: [
                BoxShadow(
                  color: _violet.withValues(alpha: .25),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(Icons.graphic_eq_rounded,
                color: Colors.white, size: 29),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'NIFI PLAYER',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                Text(
                  'موسیقی، با حال‌وهوای تو',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.isDark
                ? Icons.light_mode_rounded
                : Icons.dark_mode_rounded),
          ),
          const SizedBox(width: 4),
          IconButton.filledTonal(
            onPressed: widget.onOpenSettings,
            icon: const Icon(Icons.settings_rounded),
          ),
          IconButton.filledTonal(
            onPressed: _loadSongs,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: Colors.white.withValues(alpha: .06)),
        ),
        child: TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'جست‌وجوی آهنگ یا خواننده...',
            hintStyle: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      _search.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 17),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 27, 22, 14),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'کتابخانه موسیقی',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
          ),
          _filterChip('همه', !_favoritesOnly, () {
            setState(() => _favoritesOnly = false);
          }),
          const SizedBox(width: 7),
          _filterChip('پسندیده‌ها', _favoritesOnly, () {
            setState(() => _favoritesOnly = true);
          }),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: 'مرتب‌سازی آهنگ‌ها',
            icon: const Icon(Icons.sort_rounded, size: 21),
            onSelected: (value) => setState(() {
              if (value == 'direction') {
                _ascending = !_ascending;
              } else {
                _sortMode = value;
              }
            }),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'title', child: Text('بر اساس نام آهنگ')),
              PopupMenuItem(value: 'artist', child: Text('بر اساس خواننده')),
              PopupMenuItem(value: 'duration', child: Text('بر اساس مدت زمان')),
              PopupMenuItem(value: 'path', child: Text('بر اساس مسیر فایل')),
              PopupMenuItem(value: 'dateAdded', child: Text('بر اساس زمان اضافه‌شدن به دستگاه')),
              PopupMenuDivider(),
              PopupMenuItem(value: 'direction', child: Text('تغییر صعودی / نزولی')),
            ],
          ),
          Text(
            '$count',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _violet.withValues(alpha: .2) : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected ? _violet.withValues(alpha: .65) : Colors.white12,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: selected ? _violet : null,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _songTile(SongModel song) {
    final liked = _favorites.contains(song.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: .82),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _playSong(song),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: QueryArtworkWidget(
                    id: song.id,
                    type: ArtworkType.AUDIO,
                    artworkWidth: 54,
                    artworkHeight: 54,
                    artworkFit: BoxFit.cover,
                    nullArtworkWidget: Container(
                      width: 54,
                      height: 54,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF38305C), Color(0xFF1B5260)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: const Icon(Icons.music_note_rounded,
                          color: Colors.white70, size: 27),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        song.artist == null || song.artist == '<unknown>'
                            ? 'هنرمند ناشناس'
                            : song.artist!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatDuration(song.duration ?? 0),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _toggleFavorite(song.id),
                  icon: Icon(
                    liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: liked ? const Color(0xFFFF6B91) : null,
                    size: 20,
                  ),
                ),
                const Icon(Icons.play_circle_fill_rounded,
                    color: _violet, size: 27),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState(
    IconData icon,
    String title,
    String subtitle,
    String button,
    VoidCallback action,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 58, color: _violet),
            const SizedBox(height: 18),
            Text(title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.7,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: action,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(button),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniPlayer() {
    return StreamBuilder<int?>(
      stream: _player.currentIndexStream,
      builder: (context, indexSnapshot) {
        final index = indexSnapshot.data ?? 0;
        final songs = _playableSongs;
        if (!_hasStarted || songs.isEmpty || index < 0 || index >= songs.length) {
          return const SizedBox.shrink();
        }
        final song = songs[index];
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Material(
              color: const Color(0xFF222039),
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  if (!mounted) return;
                  Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PlayerScreen(
                      player: _player,
                      songs: songs,
                      favorites: _favorites,
                      onToggleFavorite: _toggleFavorite,
                    ),
                  ),
                );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 9),
                  child: Row(
                    children: [
                      const Icon(Icons.album_rounded,
                          color: _violet, size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(song.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700)),
                            Text(song.artist ?? 'هنرمند ناشناس',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10, color: Colors.white60)),
                          ],
                        ),
                      ),
                      StreamBuilder<PlayerState>(
                        stream: _player.playerStateStream,
                        builder: (context, snapshot) {
                          final playing = snapshot.data?.playing ?? false;
                          return IconButton(
                            onPressed: () =>
                                playing ? _player.pause() : _player.play(),
                            icon: Icon(
                              playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: Colors.white,
                            ),
                          );
                        },
                      ),
                      IconButton(
                        onPressed: _player.seekToNext,
                        icon: const Icon(Icons.skip_next_rounded,
                            color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class PlayerScreen extends StatefulWidget {
  final AudioPlayer player;
  final List<SongModel> songs;
  final Set<int> favorites;
  final ValueChanged<int> onToggleFavorite;

  const PlayerScreen({
    super.key,
    required this.player,
    required this.songs,
    required this.favorites,
    required this.onToggleFavorite,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  AudioPlayer get _player => widget.player;
  Timer? _sleepTimer;

  @override
  void dispose() {
    _sleepTimer?.cancel();
    super.dispose();
  }

  void _setSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      _player.pause();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تایمر خواب: پخش متوقف شد')),
        );
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('پخش پس از $minutes دقیقه متوقف می‌شود')),
    );
  }

  void _showQueue() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * .65,
          child: Column(children: [
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text('صف پخش', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            Expanded(child: ListView.builder(
              itemCount: widget.songs.length,
              itemBuilder: (context, index) {
                final song = widget.songs[index];
                return ListTile(
                  leading: const Icon(Icons.music_note_rounded, color: _violet),
                  title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(song.artist ?? 'هنرمند ناشناس'),
                  onTap: () {
                    _player.seek(Duration.zero, index: index);
                    _player.play();
                    Navigator.pop(context);
                  },
                );
              },
            )),
          ]),
        ),
      ),
    );
  }

  void _cycleLoop(LoopMode mode) {
    final next = switch (mode) {
      LoopMode.off => LoopMode.all,
      LoopMode.all => LoopMode.one,
      LoopMode.one => LoopMode.off,
    };
    _player.setLoopMode(next);
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_panel, _ink, _ink],
            ),
          ),
          child: SafeArea(
            child: StreamBuilder<int?>(
              stream: _player.currentIndexStream,
              builder: (context, snapshot) {
                final index = snapshot.data ?? 0;
                if (index >= widget.songs.length) {
                  return const Center(child: Text('آهنگی در صف پخش نیست'));
                }
                final song = widget.songs[index];
                final liked = widget.favorites.contains(song.id);
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Row(
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              // Always return to the library (the first route),
                              // even if another route was accidentally left above it.
                              Navigator.of(context, rootNavigator: true)
                                  .popUntil((route) => route.isFirst);
                            },
                            icon: const Icon(Icons.arrow_back_rounded, size: 20),
                            label: const Text(
                              'بازگشت به منو',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                            ),
                          ),
                          const Expanded(
                            child: Text(
                              'اکنون در حال پخش',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_horiz_rounded),
                            onSelected: (value) {
                              if (value == 'queue') _showQueue();
                              if (value == 'sleep15') _setSleepTimer(15);
                              if (value == 'sleep30') _setSleepTimer(30);
                              if (value == 'sleep60') _setSleepTimer(60);
                              if (value == 'sleepOff') {
                                _sleepTimer?.cancel();
                                _sleepTimer = null;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('تایمر خواب لغو شد')),
                                );
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'queue', child: Text('صف پخش')),
                              PopupMenuDivider(),
                              PopupMenuItem(value: 'sleep15', child: Text('توقف خودکار · ۱۵ دقیقه')),
                              PopupMenuItem(value: 'sleep30', child: Text('توقف خودکار · ۳۰ دقیقه')),
                              PopupMenuItem(value: 'sleep60', child: Text('توقف خودکار · ۶۰ دقیقه')),
                              PopupMenuItem(value: 'sleepOff', child: Text('لغو تایمر خواب')),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    StreamBuilder<PlayerState>(
                      stream: _player.playerStateStream,
                      builder: (context, state) => AnimatedScale(
                        scale: state.data?.playing == true ? 1.035 : 0.96,
                        duration: const Duration(milliseconds: 650),
                        curve: Curves.easeInOutCubic,
                        child: Container(
                      width: 270,
                      height: 270,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(34),
                        boxShadow: [
                          BoxShadow(
                            color: _violet.withValues(alpha: .25),
                            blurRadius: 48,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(34),
                        child: QueryArtworkWidget(
                          id: song.id,
                          type: ArtworkType.AUDIO,
                          artworkFit: BoxFit.cover,
                          artworkWidth: 270,
                          artworkHeight: 270,
                          nullArtworkWidget: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [_violet, Color(0xFF263D66), _cyan],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: const Icon(Icons.graphic_eq_rounded,
                                color: Colors.white, size: 110),
                          ),
                        ),
                      ),
                    ),
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 30),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  song.artist ?? 'هنرمند ناشناس',
                                  style: const TextStyle(
                                      color: Colors.white60, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () =>
                                widget.onToggleFavorite(song.id),
                            icon: Icon(
                              liked
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: liked
                                  ? const Color(0xFFFF6B91)
                                  : Colors.white70,
                              size: 27,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 25),
                      child: StreamBuilder<Duration>(
                        stream: _player.positionStream,
                        builder: (context, position) {
                          return StreamBuilder<Duration?>(
                            stream: _player.durationStream,
                            builder: (context, duration) {
                              final total = duration.data?.inMilliseconds ?? 0;
                              final current =
                                  position.data?.inMilliseconds ?? 0;
                              final value = current.clamp(0, total > 0 ? total : 1);
                              return Column(
                                children: [
                                  Slider(
                                    value: value.toDouble(),
                                    max: total > 0 ? total.toDouble() : 1,
                                    onChanged: (v) => _player.seek(
                                      Duration(milliseconds: v.toInt()),
                                    ),
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(formatDuration(current),
                                          style: const TextStyle(
                                              color: Colors.white54,
                                              fontSize: 11)),
                                      Text(formatDuration(total),
                                          style: const TextStyle(
                                              color: Colors.white54,
                                              fontSize: 11)),
                                    ],
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    StreamBuilder<PlayerState>(
                      stream: _player.playerStateStream,
                      builder: (context, snapshot) {
                        final playing = snapshot.data?.playing ?? false;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              onPressed: _player.seekToPrevious,
                              icon: const Icon(Icons.skip_previous_rounded),
                              iconSize: 38,
                            ),
                            const SizedBox(width: 22),
                            Container(
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [_violet, Color(0xFF6A58D5)],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x559B7BFF),
                                    blurRadius: 25,
                                    offset: Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: IconButton(
                                onPressed: () => playing
                                    ? _player.pause()
                                    : _player.play(),
                                icon: Icon(
                                  playing
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Colors.white,
                                ),
                                iconSize: 42,
                              ),
                            ),
                            const SizedBox(width: 22),
                            IconButton(
                              onPressed: _player.seekToNext,
                              icon: const Icon(Icons.skip_next_rounded),
                              iconSize: 38,
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PopupMenuButton<double>(
                          tooltip: 'سرعت پخش',
                          initialValue: 1.0,
                          onSelected: (speed) => _player.setSpeed(speed),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 0.75, child: Text('۰٫۷۵×')),
                            PopupMenuItem(value: 1.0, child: Text('۱× معمولی')),
                            PopupMenuItem(value: 1.25, child: Text('۱٫۲۵×')),
                            PopupMenuItem(value: 1.5, child: Text('۱٫۵×')),
                            PopupMenuItem(value: 2.0, child: Text('۲×')),
                          ],
                          child: const Padding(
                            padding: EdgeInsets.all(10),
                            child: Row(children: [Icon(Icons.speed_rounded, color: Colors.white60), SizedBox(width: 5), Text('سرعت', style: TextStyle(color: Colors.white60))]),
                          ),
                        ),
                        const SizedBox(width: 24),
                        PopupMenuButton<String>(
                          tooltip: 'تایمر خواب',
                          onSelected: (value) {
                            if (value == 'off') { _sleepTimer?.cancel(); _sleepTimer = null; }
                            if (value == '15') _setSleepTimer(15);
                            if (value == '30') _setSleepTimer(30);
                            if (value == '60') _setSleepTimer(60);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: '15', child: Text('۱۵ دقیقه')),
                            PopupMenuItem(value: '30', child: Text('۳۰ دقیقه')),
                            PopupMenuItem(value: '60', child: Text('۶۰ دقیقه')),
                            PopupMenuItem(value: 'off', child: Text('لغو تایمر')),
                          ],
                          child: const Padding(
                            padding: EdgeInsets.all(10),
                            child: Row(children: [Icon(Icons.bedtime_rounded, color: Colors.white60), SizedBox(width: 5), Text('تایمر خواب', style: TextStyle(color: Colors.white60))]),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        StreamBuilder<bool>(
                          stream: _player.shuffleModeEnabledStream,
                          builder: (context, snapshot) {
                            final on = snapshot.data ?? false;
                            return IconButton(
                              onPressed: () =>
                                  _player.setShuffleModeEnabled(!on),
                              icon: Icon(Icons.shuffle_rounded,
                                  color: on ? _violet : Colors.white54),
                            );
                          },
                        ),
                        StreamBuilder<LoopMode>(
                          stream: _player.loopModeStream,
                          builder: (context, snapshot) {
                            final mode = snapshot.data ?? LoopMode.off;
                            return IconButton(
                              onPressed: () => _cycleLoop(mode),
                              icon: Icon(
                                mode == LoopMode.one
                                    ? Icons.repeat_one_rounded
                                    : Icons.repeat_rounded,
                                color: mode == LoopMode.off
                                    ? Colors.white54
                                    : _violet,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
