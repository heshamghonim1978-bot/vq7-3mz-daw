import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../core/design.dart';
import '../data/quran_repository.dart';
import '../data/reciters_repository.dart';
import '../services/player_service.dart';
import '../services/settings.dart';
import '../widgets/app_icons.dart';
import 'reciters_screen.dart';
import '../core/nav.dart';

/// مشغل التلاوة: زر تشغيل كبير، التالي والسابق، شريط تقدم، واختيار القارئ
/// وتحميل السورة للاستماع بدون إنترنت.
class SurahPlayerScreen extends StatefulWidget {
  const SurahPlayerScreen({super.key, required this.surahNumber});

  final int surahNumber;

  @override
  State<SurahPlayerScreen> createState() => _SurahPlayerScreenState();
}

class _SurahPlayerScreenState extends State<SurahPlayerScreen> {
  final PlayerService _player = PlayerService.instance;
  late int _surah = widget.surahNumber;
  Reciter? _reciter;
  Moshaf? _moshaf;
  bool _loading = true;
  String? _error;
  double? _downloadProgress;
  bool _downloaded = false;

  @override
  void initState() {
    super.initState();
    _player.onNextSurah = () => _go(1);
    _player.onPreviousSurah = () => _go(-1);
    _init();
  }

  @override
  void dispose() {
    _player.onNextSurah = null;
    _player.onPreviousSurah = null;
    super.dispose();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final reciters = await RecitersRepository.instance.load();
      final settings = Settings.instance;
      Reciter? selected;
      for (final r in reciters) {
        if (r.id == settings.reciterId) selected = r;
      }
      selected ??= reciters.isEmpty ? null : reciters.first;
      if (selected == null) throw Exception('قائمة القراء فاضية');
      _reciter = selected;
      _moshaf = selected.moshafById(settings.moshafId);
      await _checkDownloaded();
      await _play();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  Future<void> _checkDownloaded() async {
    final reciter = _reciter;
    final moshaf = _moshaf;
    if (reciter == null || moshaf == null) return;
    final file = await RecitersRepository.instance
        .downloadedSurah(reciter.id, moshaf.id, _surah);
    if (!mounted) return;
    setState(() => _downloaded = file != null);
  }

  Future<void> _play() async {
    final reciter = _reciter;
    final moshaf = _moshaf;
    if (reciter == null || moshaf == null) return;
    final surahName = QuranRepository.instance.surah(_surah).name;
    String url;
    final local = await RecitersRepository.instance
        .downloadedSurah(reciter.id, moshaf.id, _surah);
    if (local != null) {
      url = (local as File).uri.toString();
    } else if (moshaf.hasSurah(_surah)) {
      url = moshaf.urlFor(_surah);
    } else {
      if (!mounted) return;
      setState(() {
        _error = 'القارئ ${reciter.name} (${moshaf.name}) مش متاح لهذه السورة. '
            'جرّب قارئًا آخر من القائمة.';
        _loading = false;
      });
      return;
    }
    await _player.playStream(
      url: url,
      itemId: 'surah-$_surah-${reciter.id}-${moshaf.id}',
      title: 'سورة $surahName',
      subtitle: '${reciter.name} — ${moshaf.name}',
      surah: _surah,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = _player.lastError;
    });
  }

  Future<void> _go(int delta) async {
    final next = _surah + delta;
    if (next < 1 || next > 114) return;
    setState(() {
      _surah = next;
      _downloaded = false;
    });
    await _checkDownloaded();
    await _play();
  }

  Future<void> _pickReciter() async {
    final reciter = await Navigator.of(context).push<Reciter>(
      noorRoute<Reciter>(const RecitersScreen()),
    );
    if (reciter == null) return;
    final moshaf = reciter.moshafs.isEmpty ? null : reciter.moshafs.first;
    if (moshaf == null) return;
    await Settings.instance.setReciter(
      reciterId: reciter.id,
      moshafId: moshaf.id,
      name: reciter.name,
    );
    setState(() {
      _reciter = reciter;
      _moshaf = moshaf;
    });
    await _checkDownloaded();
    await _play();
  }

  Future<void> _download() async {
    final reciter = _reciter;
    final moshaf = _moshaf;
    if (reciter == null || moshaf == null) return;
    setState(() => _downloadProgress = 0.01);
    try {
      await RecitersRepository.instance.downloadSurah(
        reciter: reciter,
        moshaf: moshaf,
        surah: _surah,
        onProgress: (value) {
          if (mounted) setState(() => _downloadProgress = value);
        },
      );
      if (!mounted) return;
      setState(() {
        _downloadProgress = null;
        _downloaded = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تحميل السورة للاستماع بدون إنترنت')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _downloadProgress = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر التحميل: $error')),
      );
    }
  }

  String _fmt(Duration? d) {
    if (d == null) return '00:00';
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surahName = QuranRepository.instance.surah(_surah).name;
    return Scaffold(
      appBar: AppBar(
        title: const Text('التلاوة'),
        actions: [
          IconButton(
            tooltip: 'تحميل السورة',
            onPressed: _downloaded || _downloadProgress != null ? null : _download,
            icon: Icon(_downloaded ? Icons.download_done : Icons.download_outlined),
          ),
        ],
      ),
      body: IslamicPattern(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppPalette.green, AppPalette.greenDeep],
                  ),
                  border: Border.all(color: AppPalette.gold.withValues(alpha: 0.4)),
                ),
                child: const Center(
                  child: AppIcon(AppIcons.quran, size: 54, color: AppPalette.gold),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'سورة $surahName',
                style: TextStyle(
                  fontFamily: AppText.quran,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppPalette.paper : AppPalette.green,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _pickReciter,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_reciter?.name ?? Settings.instance.reciterName}'
                        '${_moshaf == null ? '' : ' — ${_moshaf!.name}'}',
                        style: TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 12,
                          color: isDark ? AppPalette.gold : AppPalette.green,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.expand_more,
                          size: 16, color: isDark ? AppPalette.gold : AppPalette.green),
                    ],
                  ),
                ),
              ),
              if (_downloaded)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'محفوظة على الجهاز — تعمل بدون إنترنت',
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 10,
                      color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
                    ),
                  ),
                ),
              const Spacer(),
              if (_loading)
                const CircularProgressIndicator(color: AppPalette.gold)
              else if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppText.ui,
                      fontSize: 12,
                      height: 1.7,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                )
              else
                StreamBuilder<Duration>(
                  stream: _player.player.positionStream,
                  builder: (context, snapshot) {
                    final position = snapshot.data ?? Duration.zero;
                    final total = _player.player.duration ?? Duration.zero;
                    final max = total.inMilliseconds.toDouble();
                    return Column(
                      children: [
                        Slider(
                          value: max == 0
                              ? 0
                              : position.inMilliseconds.clamp(0, max.toInt()).toDouble(),
                          max: max == 0 ? 1 : max,
                          onChanged: max == 0
                              ? null
                              : (value) => _player.player
                                  .seek(Duration(milliseconds: value.round())),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_fmt(position),
                                  style: TextStyle(
                                      fontFamily: AppText.ui,
                                      fontSize: 11,
                                      color: isDark
                                          ? const Color(0xFFB9C7C0)
                                          : AppPalette.inkSoft)),
                              Text(_fmt(total),
                                  style: TextStyle(
                                      fontFamily: AppText.ui,
                                      fontSize: 11,
                                      color: isDark
                                          ? const Color(0xFFB9C7C0)
                                          : AppPalette.inkSoft)),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              if (_downloadProgress != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(
                    value: _downloadProgress! <= 0.01 ? null : _downloadProgress,
                    color: AppPalette.gold,
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'السورة السابقة',
                    onPressed: _surah > 1 ? () => _go(-1) : null,
                    icon: const Icon(Icons.skip_next, size: 34),
                  ),
                  const SizedBox(width: 18),
                  StreamBuilder<PlayerState>(
                    stream: _player.player.playerStateStream,
                    builder: (context, snapshot) {
                      final playing = snapshot.data?.playing ?? false;
                      final busy = snapshot.data?.processingState ==
                              ProcessingState.loading ||
                          snapshot.data?.processingState == ProcessingState.buffering;
                      return TvTap(
                        circle: true,
                        onTap: _loading || _error != null ? _init : _player.toggle,
                        child: Container(
                          width: 82,
                          height: 82,
                          decoration: const BoxDecoration(
                            color: AppPalette.gold,
                            shape: BoxShape.circle,
                          ),
                          child: busy
                              ? const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: AppPalette.greenDeep),
                                )
                              : Icon(
                                  playing ? Icons.pause : Icons.play_arrow,
                                  size: 44,
                                  color: AppPalette.greenDeep,
                                ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 18),
                  IconButton(
                    tooltip: 'السورة التالية',
                    onPressed: _surah < 114 ? () => _go(1) : null,
                    icon: const Icon(Icons.skip_previous, size: 34),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'التحكم من الإشعار وشاشة القفل يعمل تلقائيًا',
                style: TextStyle(
                  fontFamily: AppText.ui,
                  fontSize: 10,
                  color: isDark ? const Color(0xFF8FA39A) : AppPalette.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
