import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../data/radio_stations.dart';
import '../services/player_service.dart';
import '../services/settings.dart';

class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  final PlayerService _player = PlayerService.instance;
  Set<int> _favorites = <int>{};
  String? _shownError;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _favorites = Settings.instance.favoriteStations;
    _player.addListener(_onPlayerChanged);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_player.sleepAt != null && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _player.removeListener(_onPlayerChanged);
    _ticker?.cancel();
    super.dispose();
  }

  void _onPlayerChanged() {
    if (!mounted) return;
    final error = _player.lastError;
    if (error != null && error != _shownError) {
      _shownError = error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
    setState(() {});
  }

  Future<void> _play(RadioStation station) async {
    if (_player.stationId == station.id && _player.player.playing) {
      await _player.toggle();
      return;
    }
    await _player.playStream(
      url: station.url,
      itemId: 'radio-${station.id}',
      title: station.name,
      subtitle: '${station.country} · ${station.broadcaster}',
      stationId: station.id,
    );
  }

  Future<void> _toggleFavorite(RadioStation station) async {
    await Settings.instance.toggleFavoriteStation(station.id);
    setState(() => _favorites = Settings.instance.favoriteStations);
  }

  void _showSleepSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('مؤقت النوم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              for (final minutes in const [15, 30, 45, 60])
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: Text('$minutes دقيقة'),
                  onTap: () {
                    _player.startSleepTimer(Duration(minutes: minutes));
                    Navigator.pop(context);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.timer_off_outlined),
                title: const Text('إلغاء المؤقت'),
                onTap: () {
                  _player.cancelSleepTimer();
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _sleepLabel() {
    final left = _player.sleepRemaining;
    if (left == null) return 'مؤقت النوم';
    final minutes = left.inMinutes;
    final seconds = left.inSeconds % 60;
    return 'النوم بعد $minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sorted = [...kRadioStations]
      ..sort((a, b) {
        final fa = _favorites.contains(a.id) ? 0 : 1;
        final fb = _favorites.contains(b.id) ? 0 : 1;
        if (fa != fb) return fa.compareTo(fb);
        return a.id.compareTo(b.id);
      });

    return Scaffold(
      appBar: AppBar(title: const Text('إذاعات القرآن الكريم')),
      body: Column(
        children: [
          if (_player.title != null) _nowPlaying(theme),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
              itemCount: sorted.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                if (index == sorted.length) return _attribution(theme);
                final station = sorted[index];
                return _stationTile(station, theme);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _stationTile(RadioStation station, ThemeData theme) {
    final isCurrent = _player.stationId == station.id;
    final isPlaying = isCurrent && _player.player.playing;
    return Card(
      color: isCurrent ? theme.colorScheme.primary.withValues(alpha: 0.08) : null,
      child: ListTile(
        onTap: () => _play(station),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
          child: Icon(
            isPlaying ? Icons.graphic_eq : Icons.play_arrow,
            color: theme.colorScheme.primary,
          ),
        ),
        title: Text(
          station.name,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        subtitle: Text('${station.country} · ${station.broadcaster}'),
        trailing: IconButton(
          tooltip: 'مفضلة',
          onPressed: () => _toggleFavorite(station),
          icon: Icon(
            _favorites.contains(station.id) ? Icons.bookmark : Icons.bookmark_border,
            color: _favorites.contains(station.id) ? theme.colorScheme.secondary : null,
          ),
        ),
      ),
    );
  }

  Widget _nowPlaying(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: _player.toggle,
                icon: Icon(
                  _player.player.playing ? Icons.pause_circle : Icons.play_circle,
                  size: 40,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _player.title ?? '',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      _player.subtitle ?? '',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              StreamBuilder<PlayerState>(
                stream: _player.player.playerStateStream,
                builder: (context, snapshot) {
                  final state = snapshot.data;
                  if (state?.processingState == ProcessingState.loading ||
                      state?.processingState == ProcessingState.buffering) {
                    return const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton.icon(
                onPressed: _showSleepSheet,
                icon: const Icon(Icons.bedtime_outlined, size: 18, color: Colors.white),
                label: Text(
                  _sleepLabel(),
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
              TextButton.icon(
                onPressed: _player.stop,
                icon: const Icon(Icons.stop_circle_outlined, size: 18, color: Colors.white),
                label: const Text('إيقاف', style: TextStyle(color: Colors.white, fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _attribution(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      child: Text(
        'الروابط من بث كل جهة رسميًا، وتم التحقق منها في 21 ديسمبر 2026. '
        'إعادة البث داخل تطبيق تحتاج إذن كل جهة قبل النشر في المتاجر.',
        style: theme.textTheme.bodySmall?.copyWith(color: theme.hintColor),
        textAlign: TextAlign.center,
      ),
    );
  }
}
