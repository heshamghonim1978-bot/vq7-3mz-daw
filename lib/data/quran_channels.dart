/// قنوات القرآن الفضائية العربية المتحقق منها بالصورة في تقرير الأساس
/// (21 ديسمبر 2026). ما تُضاف أي قناة غير موجودة في التقرير.
class QuranChannel {
  const QuranChannel({
    required this.id,
    required this.name,
    required this.country,
    required this.url,
    required this.broadcaster,
    this.note,
  });

  final int id;
  final String name;
  final String country;
  final String url;
  final String broadcaster;
  final String? note;
}

const List<QuranChannel> kQuranChannels = [
  QuranChannel(
    id: 1,
    name: 'قناة القرآن الكريم',
    country: 'السعودية',
    url: 'https://m3u8-byte.alwaysdata.net/live/7.m3u8',
    broadcaster: 'هيئة الإذاعة والتلفزيون',
    note: 'البث عبر وسيط عام وليس CDN رسمي',
  ),
  QuranChannel(
    id: 2,
    name: 'قناة السنة النبوية',
    country: 'السعودية',
    url: 'https://m3u8-byte.alwaysdata.net/live/6.m3u8',
    broadcaster: 'هيئة الإذاعة والتلفزيون',
    note: 'البث عبر وسيط عام وليس CDN رسمي',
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
