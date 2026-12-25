import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../core/design.dart';
import '../widgets/choice_dropdown.dart';
import '../data/ayah_audio.dart';
import '../main.dart' show backgroundAudioReady;
import '../data/quran_repository.dart';
import '../services/hifz_download_service.dart';
import '../services/settings.dart';

/// الحفظ والمراجعة: تكرار آية أو مقطع بسرعة ووقفة يختارها، إخفاء النص
/// للاختبار، وتعليم الآيات المحفوظة لكل سورة. بلا ذكاء اصطناعي وبلا تقييم.
class HifzScreen extends StatefulWidget {
  const HifzScreen({super.key});

  @override
  State<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends State<HifzScreen> {
  final Settings _settings = Settings.instance;
  final AudioPlayer _player = AudioPlayer();

  Surah? _surah;
  int _from = 1;
  int _to = 1;
  bool _playing = false;
  bool _cancelled = false;
  int? _currentAyah;
  int _currentRepeat = 0;
  String? _error;
  Set<int> _memorized = {};
  final Set<int> _revealed = {};

  bool _downloaded = false;
  bool _downloading = false;
  int _downloadDone = 0;
  int _downloadTotal = 0;
  int? _estimateBytes;
  bool _cancelDownload = false;
  int _downloadedBytes = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await QuranRepository.instance.load();
    if (!mounted) return;
    final surah = QuranRepository.instance.surah(1);
    setState(() {
      _surah = surah;
      _from = 1;
      _to = surah.ayahCount.clamp(1, 7);
      _memorized = _settings.hifzMemorized(surah.number);
    });
    await _refreshDownloadState();
  }

  /// يحدّث حالة التحميل أوفلاين للسورة والقارئ الحاليين.
  Future<void> _refreshDownloadState() async {
    final surah = _surah;
    if (surah == null) return;
    final service = HifzDownloadService.instance;
    final reciter = _settings.hifzReciter;
    final downloaded =
        await service.isDownloaded(reciter, surah.number, surah.ayahCount);
    final bytes =
        downloaded ? await service.downloadedBytes(reciter, surah.number) : 0;
    if (!mounted) return;
    setState(() {
      _downloaded = downloaded;
      _downloadedBytes = bytes;
      _estimateBytes = null;
    });
    if (!downloaded) {
      final estimate =
          await service.estimateBytes(reciter, surah.number, surah.ayahCount);
      if (!mounted) return;
      setState(() => _estimateBytes = estimate);
    }
  }

  Future<void> _downloadSurah() async {
    final surah = _surah;
    if (surah == null || _downloading) return;
    setState(() {
      _downloading = true;
      _cancelDownload = false;
      _downloadDone = 0;
      _downloadTotal = surah.ayahCount;
      _error = null;
    });
    await HifzDownloadService.instance.download(
      reciter: _settings.hifzReciter,
      surah: surah.number,
      ayahCount: surah.ayahCount,
      isCancelled: () => _cancelDownload,
      onProgress: (done, total) {
        if (!mounted) return;
        setState(() {
          _downloadDone = done;
          _downloadTotal = total;
        });
      },
    );
    if (!mounted) return;
    setState(() => _downloading = false);
    await _refreshDownloadState();
    if (!mounted) return;
    if (!_downloaded) {
      setState(() => _error =
          'التحميل ما اكتملش. جرّب تاني — الملفات اللي نزلت مش هتتحمّل مرتين.');
    }
  }

  Future<void> _deleteSurah() async {
    final surah = _surah;
    if (surah == null) return;
    await HifzDownloadService.instance
        .delete(_settings.hifzReciter, surah.number);
    await _refreshDownloadState();
  }

  /// يشغّل آية من الملف المحلي لو محمّل، وإلا من الشبكة.
  ///
  /// لازم كل مصدر صوت يكون معاه MediaItem، وإلا just_audio_background بيرمي
  /// استثناء قبل ما يحاول يشغّل أي حاجة — وده اللي كان بيخلّي التلاوة "تفشل"
  /// مع إن النت شغال.
  Future<void> _setSource(int ayah) async {
    final surah = _surah;
    if (surah == null) return;
    final reciter = _settings.hifzReciter;
    final tag = backgroundAudioReady.value
        ? MediaItem(
            id: 'hifz-$reciter-${surah.number}-$ayah',
            title: 'سورة ${surah.name} — آية $ayah',
            artist: reciter,
          )
        : null;
    final file = await HifzDownloadService.instance
        .fileFor(reciter, surah.number, ayah);
    if (await file.exists()) {
      await _player.setAudioSource(AudioSource.file(file.path, tag: tag));
    } else {
      await _player.setAudioSource(AudioSource.uri(
        Uri.parse(AyahAudio.url(
          reciter: reciter,
          surah: surah.number,
          ayah: ayah,
        )),
        tag: tag,
      ));
    }
    await _player.setSpeed(_settings.hifzSpeed);
  }

  /// بيتقفل لما المستخدم يوقف التشغيل، عشان الانتظار يخلص فورًا.
  Completer<void>? _cancelSignal;

  @override
  void dispose() {
    _cancelled = true;
    if (_cancelSignal?.isCompleted == false) _cancelSignal!.complete();
    _player.dispose();
    super.dispose();
  }

  /// يستنى الملف يخلص فعلًا.
  ///
  /// `play()` بيرجع أول ما الصوت يبدأ، مش لما يخلص، فالاعتماد عليه كان بيقطع
  /// الآية في نصها وينتقل للي بعدها — وده اللي كان بيعلّم نهاية غلط.
  Future<void> _waitForPlaybackEnd() async {
    final completer = Completer<void>();
    StreamSubscription<ProcessingState>? sub;
    void finish() {
      if (!completer.isCompleted) completer.complete();
      sub?.cancel();
    }

    sub = _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) finish();
    });
    final cancel = _cancelSignal;
    if (cancel != null) unawaited(cancel.future.then((_) => finish()));
    await completer.future;
  }

  Future<void> _stop() async {
    _cancelled = true;
    if (_cancelSignal?.isCompleted == false) _cancelSignal!.complete();
    await _player.stop();
    if (!mounted) return;
    setState(() {
      _playing = false;
      _currentAyah = null;
      _currentRepeat = 0;
    });
  }

  Future<void> _playRange() async {
    final surah = _surah;
    if (surah == null || _playing) return;
    setState(() {
      _playing = true;
      _cancelled = false;
      _error = null;
    });
    final repeat = _settings.hifzRepeat;
    final pause = Duration(seconds: _settings.hifzPauseSeconds);
    _cancelSignal = Completer<void>();
    for (var ayah = _from; ayah <= _to; ayah++) {
      if (_cancelled) break;
      if (mounted) setState(() => _currentAyah = ayah);
      for (var round = 0; round < repeat; round++) {
        if (_cancelled) break;
        if (mounted) setState(() => _currentRepeat = round + 1);
        try {
          await _setSource(ayah);
          await _player.play();
        } catch (error) {
          if (mounted) {
            setState(() {
              _error = 'تعذّر تشغيل التلاوة. جرّب تاني — لو مفيش نت اتأكد من الاتصال.';
              _playing = false;
              _currentAyah = null;
            });
          }
          return;
        }
        // الوقفة بتبدأ بعد ما الملف يخلص، مش بعد ما يبدأ.
        await _waitForPlaybackEnd();
        if (_cancelled) break;
        if (round < repeat - 1 && pause.inMilliseconds > 0) {
          await Future<void>.delayed(pause);
        }
      }
      if (_cancelled) break;
      if (pause.inMilliseconds > 0) {
        await Future<void>.delayed(pause);
      }
    }
    _cancelSignal = null;
    if (!mounted) return;
    setState(() {
      _playing = false;
      _currentAyah = null;
      _currentRepeat = 0;
    });
  }

  Future<void> _playSingle(int ayah) async {
    final surah = _surah;
    if (surah == null) return;
    await _stop();
    setState(() {
      _currentAyah = ayah;
      _playing = true;
      _cancelled = false;
    });
    _cancelSignal = Completer<void>();
    try {
      await _setSource(ayah);
      await _player.play();
      await _waitForPlaybackEnd();
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر تحميل التلاوة.');
    }
    _cancelSignal = null;
    if (!mounted) return;
    setState(() {
      _playing = false;
      _currentAyah = null;
    });
  }

  Future<void> _pickSurah() async {
    final repo = QuranRepository.instance;
    final selected = await showModalBottomSheet<Surah>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        String query = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final list = repo.surahs
                .where((s) => query.isEmpty || s.name.contains(query.trim()))
                .toList();
            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.7,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'ابحث باسم السورة',
                        isDense: true,
                        prefixIcon: Icon(Icons.search, size: 20),
                      ),
                      style: const TextStyle(fontFamily: AppText.ui),
                      onChanged: (value) => setSheetState(() => query = value),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        final surah = list[index];
                        return ListTile(
                          title: Text(surah.name,
                              style: const TextStyle(fontFamily: AppText.ui)),
                          subtitle: Text('${surah.ayahCount} آية',
                              style: const TextStyle(fontFamily: AppText.ui)),
                          trailing: Text('${surah.number}',
                              style: const TextStyle(fontFamily: AppText.ui)),
                          onTap: () => Navigator.pop(context, surah),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (selected == null) return;
    await _stop();
    setState(() {
      _surah = selected;
      _from = 1;
      _to = selected.ayahCount.clamp(1, 7);
      _memorized = _settings.hifzMemorized(selected.number);
      _revealed.clear();
    });
    await _refreshDownloadState();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppPalette.gold : AppPalette.green;
    final surah = _surah;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الحفظ والمراجعة',
            style: TextStyle(fontFamily: AppText.ui, fontSize: 16)),
        actions: [
          if (_playing)
            IconButton(
              tooltip: 'إيقاف',
              onPressed: _stop,
              icon: const Icon(Icons.stop_circle_outlined),
            )
          else
            IconButton(
              tooltip: 'تشغيل المقطع',
              onPressed: _playRange,
              icon: const Icon(Icons.play_circle_outline),
            ),
        ],
      ),
      body: IslamicPattern(
        child: surah == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _pickSurah,
                                  icon: const Icon(Icons.menu_book_outlined, size: 18),
                                  label: Text(surah.name,
                                      style: const TextStyle(fontFamily: AppText.ui)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text('${surah.ayahCount} آية',
                                  style: const TextStyle(
                                      fontFamily: AppText.ui, fontSize: 11)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Text('من',
                                  style: TextStyle(fontFamily: AppText.ui)),
                              const SizedBox(width: 6),
                              _numberPicker(
                                value: _from,
                                max: surah.ayahCount,
                                onChanged: (value) => setState(() {
                                  _from = value;
                                  if (_to < _from) _to = _from;
                                }),
                              ),
                              const SizedBox(width: 14),
                              const Text('إلى',
                                  style: TextStyle(fontFamily: AppText.ui)),
                              const SizedBox(width: 6),
                              _numberPicker(
                                value: _to,
                                max: surah.ayahCount,
                                onChanged: (value) => setState(() {
                                  _to = value;
                                  if (_from > _to) _from = _to;
                                }),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ChoiceDropdown<int>(
                                  label: 'التكرار',
                                  value: _settings.hifzRepeat,
                                  items: const [1, 2, 3, 5, 7, 10],
                                  onChanged: (value) async {
                                    await _settings.setHifzRepeat(value);
                                    setState(() {});
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ChoiceDropdown<int>(
                                  label: 'الوقفة (ثانية)',
                                  value: _settings.hifzPauseSeconds,
                                  items: const [0, 1, 2, 3, 5],
                                  onChanged: (value) async {
                                    await _settings.setHifzPauseSeconds(value);
                                    setState(() {});
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ChoiceDropdown<double>(
                                  label: 'السرعة',
                                  value: _settings.hifzSpeed,
                                  items: const [0.75, 1.0, 1.25],
                                  valueLabel: (value) => '${value}x',
                                  onChanged: (value) async {
                                    await _settings.setHifzSpeed(value);
                                    setState(() {});
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          DropdownButton<String>(
                            isExpanded: true,
                            value: _settings.hifzReciter,
                            items: [
                              for (final name in AyahAudio.reciters.keys)
                                DropdownMenuItem(
                                  value: name,
                                  child: Text(name,
                                      style:
                                          const TextStyle(fontFamily: AppText.ui)),
                                ),
                            ],
                            onChanged: (value) async {
                              if (value == null) return;
                              await _settings.setHifzReciter(value);
                              setState(() {});
                              await _refreshDownloadState();
                            },
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('إخفاء النص للاختبار',
                                style: TextStyle(fontFamily: AppText.ui, fontSize: 14)),
                            subtitle: const Text('اضغط على أي آية تكشفها',
                                style: TextStyle(fontFamily: AppText.ui, fontSize: 11)),
                            value: _settings.hifzHideText,
                            activeColor: accent,
                            onChanged: (value) async {
                              await _settings.setHifzHideText(value);
                              setState(() => _revealed.clear());
                            },
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _playing
                                ? 'بيتكرر الآن: آية $_currentAyah — مرة $_currentRepeat من ${_settings.hifzRepeat}'
                                : 'المقطع: من $_from إلى $_to',
                            style: TextStyle(
                                fontFamily: AppText.ui,
                                fontSize: 12,
                                color: accent,
                                fontWeight: FontWeight.w600),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 6),
                            Text(_error!,
                                style: const TextStyle(
                                    fontFamily: AppText.ui,
                                    fontSize: 12,
                                    color: Colors.redAccent)),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _playing ? _stop : _playRange,
                                  icon: Icon(_playing
                                      ? Icons.stop
                                      : Icons.play_arrow),
                                  label: Text(_playing ? 'إيقاف' : 'تشغيل المقطع',
                                      style:
                                          const TextStyle(fontFamily: AppText.ui)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'محفوظ من هذه السورة: ${_memorized.length} من ${surah.ayahCount}',
                            style: const TextStyle(
                                fontFamily: AppText.ui,
                                fontWeight: FontWeight.w700,
                                fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: surah.ayahCount == 0
                                  ? 0
                                  : _memorized.length / surah.ayahCount,
                              minHeight: 8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'علامة «حفظت» بتحطها بنفسك — مفيش تقييم ولا تصحيح آلي.',
                            style: TextStyle(fontFamily: AppText.ui, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('تلاوة السورة أوفلاين',
                              style: TextStyle(
                                  fontFamily: AppText.ui,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: accent)),
                          const SizedBox(height: 6),
                          if (_downloading) ...[
                            Text(
                              'بيتحمّل: $_downloadDone من $_downloadTotal آية',
                              style: const TextStyle(
                                  fontFamily: AppText.ui, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: _downloadTotal == 0
                                    ? null
                                    : _downloadDone / _downloadTotal,
                                minHeight: 8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _cancelDownload = true),
                              child: const Text('إيقاف التحميل',
                                  style: TextStyle(fontFamily: AppText.ui)),
                            ),
                          ] else if (_downloaded) ...[
                            Text(
                              'متاحة أوفلاين (${HifzDownloadService.formatBytes(_downloadedBytes)}) — التكرار بيشتغل بدون إنترنت.',
                              style: const TextStyle(
                                  fontFamily: AppText.ui, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: _deleteSurah,
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: const Text('حذف التلاوة من الجهاز',
                                  style: TextStyle(fontFamily: AppText.ui)),
                            ),
                          ] else ...[
                            Text(
                              _estimateBytes == null
                                  ? 'بنجهّز الحجم التقديري…'
                                  : 'الحجم التقديري: ${HifzDownloadService.formatBytes(_estimateBytes!)} (${surah.ayahCount} آية)',
                              style: const TextStyle(
                                  fontFamily: AppText.ui, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.icon(
                              onPressed: _estimateBytes == null
                                  ? null
                                  : _downloadSurah,
                              icon: const Icon(Icons.download, size: 18),
                              label: const Text('تحميل تلاوة السورة',
                                  style: TextStyle(fontFamily: AppText.ui)),
                            ),
                          ],
                          const SizedBox(height: 4),
                          const Text(
                            'التحميل مرة واحدة لكل سورة ولكل قارئ، والملف الموجود مش بيتحمّل تاني.',
                            style: TextStyle(fontFamily: AppText.ui, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var ayah = 1; ayah <= surah.ayahCount; ayah++)
                    _ayahCard(surah, ayah, isDark, accent),
                  const SizedBox(height: 8),
                  Text(
                    'التلاوة: ${AyahAudio.sourceName} — ${_settings.hifzReciter}. النص: Tanzil.net (رسم عثماني).',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(text,
            style: const TextStyle(fontFamily: AppText.ui, fontSize: 12)),
      );

  Widget _numberPicker({
    required int value,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    return DropdownButton<int>(
      value: value.clamp(1, max),
      items: [
        for (var i = 1; i <= max; i++)
          DropdownMenuItem(value: i, child: Text('$i')),
      ],
      onChanged: (selected) {
        if (selected != null) onChanged(selected);
      },
    );
  }

  Widget _ayahCard(Surah surah, int ayah, bool isDark, Color accent) {
    final memorized = _memorized.contains(ayah);
    final hidden = _settings.hifzHideText && !_revealed.contains(ayah);
    final active = _currentAyah == ayah;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppPalette.green : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: active
                ? accent
                : (memorized ? AppPalette.gold : Colors.transparent),
            width: active ? 2 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: accent.withValues(alpha: 0.15),
                child: Text('$ayah',
                    style: TextStyle(
                        fontFamily: AppText.ui,
                        fontSize: 11,
                        color: accent,
                        fontWeight: FontWeight.w700)),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'تلاوة هذه الآية',
                iconSize: 20,
                onPressed: () => _playSingle(ayah),
                icon: const Icon(Icons.play_circle_outline),
              ),
              IconButton(
                tooltip: memorized ? 'إلغاء علامة الحفظ' : 'حفظتها',
                iconSize: 20,
                onPressed: () async {
                  final added = await _settings.toggleHifzMemorized(
                      surah.number, ayah);
                  setState(() {
                    if (added) {
                      _memorized = {..._memorized, ayah};
                    } else {
                      _memorized = {..._memorized}..remove(ayah);
                    }
                  });
                },
                icon: Icon(
                  memorized ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: memorized ? AppPalette.gold : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (hidden)
            InkWell(
              onTap: () => setState(() => _revealed.add(ayah)),
              child: Container(
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: (isDark ? Colors.white : Colors.black)
                      .withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('النص مخفي — اضغط للكشف',
                    style: TextStyle(fontFamily: AppText.ui, fontSize: 12)),
              ),
            )
          else
            Text(
              surah.ayahs[ayah - 1],
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: AppText.quran,
                fontSize: 20,
                height: 1.9,
                color: isDark ? AppPalette.paper : AppPalette.ink,
              ),
            ),
        ],
      ),
    );
  }
}
