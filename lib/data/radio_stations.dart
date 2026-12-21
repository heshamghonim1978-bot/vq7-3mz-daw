/// إذاعات القرآن الكريم العربية المتحقق من روابطها في تقرير الأساس (21 ديسمبر 2026).
/// لا تُضاف أي إذاعة غير موجودة في التقرير، ولا تُغيَّر الروابط إلا بفحص جديد.
class RadioStation {
  const RadioStation({
    required this.id,
    required this.name,
    required this.country,
    required this.url,
    required this.broadcaster,
    this.isHls = false,
  });

  final int id;
  final String name;
  final String country;
  final String url;
  final String broadcaster;
  final bool isHls;
}

const List<RadioStation> kRadioStations = [
  RadioStation(
    id: 1,
    name: 'إذاعة القرآن الكريم من القاهرة',
    country: 'مصر',
    url: 'https://stream.radiojar.com/8s5u5tpdtwzuv',
    broadcaster: 'الهيئة الوطنية للإعلام',
  ),
  RadioStation(
    id: 2,
    name: 'إذاعة القرآن الكريم',
    country: 'السعودية',
    url: 'http://n01.radiojar.com/0tpy1h0kxtzuv',
    broadcaster: 'هيئة الإذاعة والتلفزيون',
  ),
  RadioStation(
    id: 3,
    name: 'إذاعة القرآن الكريم من مكة المكرمة',
    country: 'السعودية',
    url: 'https://n05.radiojar.com/4wqre23fytzuv',
    broadcaster: 'هيئة الإذاعة والتلفزيون',
  ),
  RadioStation(
    id: 4,
    name: 'إذاعة نداء الإسلام',
    country: 'السعودية',
    url: 'https://live.kwikmotion.com/sbrksanedaradiolive/srpksanedaradio/playlist.m3u8',
    broadcaster: 'هيئة الإذاعة والتلفزيون',
    isHls: true,
  ),
  RadioStation(
    id: 5,
    name: 'إذاعة القرآن الكريم — الشارقة',
    country: 'الإمارات',
    url: 'https://live.kwikmotion.com/smcquranlive/quranradiolive/playlist.m3u8',
    broadcaster: 'هيئة الشارقة للإذاعة والتلفزيون',
    isHls: true,
  ),
  RadioStation(
    id: 6,
    name: 'إذاعة القرآن الكريم 106.1 FM',
    country: 'البحرين',
    url: 'https://5c7b683162943.streamlock.net/live/ngrp:radio-106-1_all/playlist.m3u8',
    broadcaster: 'وزارة الإعلام',
    isHls: true,
  ),
  // إذاعة القرآن الكريم الأردنية (jrtv-live.ercdn.net/jrradio/quranradio.m3u8)
  // اتشالت مؤقتًا: الرابط شغال من عندنا (200 + HLS + صوت AAC) لكنه فشل على
  // جهاز المستخدم في مصر، ومفيش رابط رسمي بديل متحقق. ترجع لما يتأكد بديل.
  RadioStation(
    id: 8,
    name: 'إذاعة القرآن الكريم',
    country: 'الجزائر',
    url: 'https://webradio1.tda.dz:8001/Coran_64K.mp3',
    broadcaster: 'الإذاعة الجزائرية',
  ),
  RadioStation(
    id: 9,
    name: 'برنامج القرآن الكريم',
    country: 'عُمان',
    url: 'https://partwota.cdn.mgmlcdn.com/quranrdoorg/quranrdo.stream_aac/chunklist.m3u8',
    broadcaster: 'إذاعة سلطنة عمان',
    isHls: true,
  ),
  RadioStation(
    id: 10,
    name: 'Quran Radio 93.3',
    country: 'لبنان',
    url: 'https://audio.osina.cloud:7987/stream',
    broadcaster: 'محطة لبنانية خاصة',
  ),
  RadioStation(
    id: 11,
    name: 'إذاعة المنير',
    country: 'ليبيا',
    url: 'https://live.munir.ly/proxy/almunirtip/stream',
    broadcaster: 'محطة ليبية خاصة',
  ),
  RadioStation(
    id: 12,
    name: 'إذاعة الزيتونة للقرآن الكريم',
    country: 'تونس',
    url: 'https://radio.radiotunisienne.tn/radiozaitouna',
    broadcaster: 'الإذاعة التونسية',
  ),
];
