import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../main.dart' show backgroundAudioReady;

/// مشغّل واحد لكل التطبيق: الإذاعات والتلاوات، مع تحكم من الإشعار وشاشة القفل
/// عبر just_audio_background، ومؤقت نوم.
class PlayerService extends ChangeNotifier {
  PlayerService._() {
    player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.ready) {
        _connectTimeout?.cancel();
      }
    });
  }

  static final PlayerService instance = PlayerService._();

  final AudioPlayer player = AudioPlayer();
  Timer? _connectTimeout;

  String? title;
  String? subtitle;
  int? stationId;
  int? currentSurah;
  bool isSurah = false;
  VoidCallback? onNextSurah;
  VoidCallback? onPreviousSurah;
  String? lastError;
  Timer? _sleepTimer;
  DateTime? sleepAt;

  Duration? get sleepRemaining {
    final at = sleepAt;
    if (at == null) return null;
    final left = at.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  Future<void> playStream({
    required String url,
    required String itemId,
    required String title,
    required String subtitle,
    int? stationId,
    int? surah,
  }) async {
    this.title = title;
    this.subtitle = subtitle;
    this.stationId = stationId;
    this.currentSurah = surah;
    this.isSurah = surah != null;
    lastError = null;
    notifyListeners();
    try {
      final tag = backgroundAudioReady.value
          ? MediaItem(id: itemId, title: title, artist: subtitle)
          : null;
      await player.setAudioSource(
        AudioSource.uri(Uri.parse(url), tag: tag),
      );
      unawaited(player.play());
      _connectTimeout?.cancel();
      _connectTimeout = Timer(const Duration(seconds: 30), () {
        final state = player.processingState;
        if (state == ProcessingState.loading || state == ProcessingState.buffering) {
          lastError = 'تعذّر تشغيل «$title» خلال 30 ثانية. قد يكون البث متوقفًا '
              'أو محجوبًا على شبكتك.';
          notifyListeners();
          unawaited(player.stop());
        }
      });
    } catch (error) {
      lastError = 'تعذّر تشغيل البث: $error';
      notifyListeners();
    }
  }

  Future<void> toggle() async {
    if (player.playing) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  Future<void> stop() async {
    await player.stop();
    title = null;
    subtitle = null;
    stationId = null;
    cancelSleepTimer();
    notifyListeners();
  }

  void startSleepTimer(Duration duration) {
    cancelSleepTimer();
    sleepAt = DateTime.now().add(duration);
    _sleepTimer = Timer(duration, () async {
      await player.pause();
      sleepAt = null;
      notifyListeners();
    });
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    sleepAt = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    player.dispose();
    super.dispose();
  }
}
