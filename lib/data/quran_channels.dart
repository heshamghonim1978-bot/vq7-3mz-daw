/// قنوات القرآن الفضائية العربية.
///
/// ممنوع أي قناة تابعة لبث شيعي أو لمؤسسة شيعية. القناة العراقية اللي كانت
/// هنا (Alquran على ktvlive.online) اتشالت: البث بتاع مجموعة قنوات كربلاء
/// الفضائية (karbala-tv.iq) التابعة للعتبة الحسينية، يعني بث شيعي. كل رابط هنا اتفحص إنه بيرد ببث حقيقي
/// (master playlist فيه مقاطع) — الروابط الميتة بتتشال أو بتتبدل، مفيش قناة
/// بتفتح على شاشة فاضية.
class QuranChannel {
  const QuranChannel({
    required this.id,
    required this.name,
    required this.country,
    required this.url,
    required this.broadcaster,
    this.note,
    this.altUrls = const [],
  });

  final int id;
  final String name;
  final String country;
  final String url;
  final String broadcaster;
  final String? note;

  /// نسخ بديلة لنفس القناة على نفس الجهة (جودات مختلفة)، بتتجرّب بالترتيب
  /// لو الرابط الأساسي ما اشتغلش على جهاز المستخدم.
  final List<String> altUrls;

  /// كل روابط القناة بالترتيب: الأساسي ثم البدائل.
  List<String> get playUrls => [url, ...altUrls];
}

const List<QuranChannel> kQuranChannels = [
  QuranChannel(
    id: 1,
    name: 'قناة قطر للقرآن الكريم',
    country: 'قطر',
    // كل الروابط دي على شبكة أكاماي الرسمية للمؤسسة القطرية للإعلام، ونفس
    // القناة بالظبط بجودات مختلفة. مسار 20000612-b اللي بيعلنه الـmaster
    // بترجع نسخه 404، فمش بنستخدمه ومش بنستخدم الـmaster نفسه (ممكن يختار
    // نسخة ميتة ويفضل واقف) — بنجرّب الجودات واحدة ورا التانية.
    url: 'https://qatartv.akamaized.net/hls/live/20000612/qtvquran/master480p.m3u8',
    altUrls: [
      'https://qatartv.akamaized.net/hls/live/20000612/qtvquran/master360p.m3u8',
      'https://qatartv.akamaized.net/hls/live/20000612/qtvquran/master576p.m3u8',
      'https://qatartv.akamaized.net/hls/live/20000612/qtvquran/master720p.m3u8',
    ],
    broadcaster: 'المؤسسة القطرية للإعلام (تلفزيون قطر)',
    note: 'بث رسمي عبر شبكة أكاماي — أربع جودات، والمشغل بيجرّبها بالترتيب',
  ),
  QuranChannel(
    id: 3,
    name: 'إذاعة القرآن الكريم (بث مرئي)',
    country: 'السعودية',
    url: 'https://live.kwikmotion.com/sbrksaquranradiolive/srpksaquranradio/playlist.m3u8',
    broadcaster: 'هيئة الإذاعة والتلفزيون',
  ),
  QuranChannel(
    id: 4,
    name: 'اقرأ قرآن',
    country: 'السعودية',
    url: 'https://playlist.fasttvcdn.com/pl/dlkqw1ftuvuuzkcb4pxdcg/Iqraafasttv2/playlist.m3u8',
    broadcaster: 'شبكة اقرأ',
  ),
  QuranChannel(
    id: 5,
    name: 'قناة البحرين القرآن',
    country: 'البحرين',
    url: 'https://5c7b683162943.streamlock.net/live/ngrp:bahrainquran_all/playlist.m3u8',
    broadcaster: 'وزارة الإعلام',
  ),
  QuranChannel(
    id: 6,
    name: 'قناة الشارقة القرآن',
    country: 'الإمارات',
    url: 'https://live.kwikmotion.com/smcquranlive/quranradiolive/playlist.m3u8',
    broadcaster: 'هيئة الشارقة للإذاعة والتلفزيون',
  ),
  QuranChannel(
    id: 7,
    name: 'قناة مكة',
    country: 'السعودية',
    url: 'https://media2.streambrothers.com:1936/8122/8122/playlist.m3u8',
    broadcaster: 'قناة مكة',
    note: 'قناة دينية عامة وليست قرآنًا فقط',
  ),
];
