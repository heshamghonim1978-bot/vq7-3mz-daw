import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/dreams_repository.dart';
import '../data/library_repository.dart';

/// شاشة المصادر والتراخيص: كل محتوى في التطبيق لازم يكون مصدره مكتوب هنا.
/// الشفافية دي شرط في رخصة بعض النصوص، وشرط عند صاحب التطبيق نفسه.
class SourcesScreen extends StatelessWidget {
  const SourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('المصادر والتراخيص',
            style: TextStyle(fontFamily: AppText.ui)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _Card(
            title: 'نص المصحف',
            lines: const [
              'المصدر: Tanzil.net — نص quran-uthmani (رواية حفص عن عاصم)، رخصة CC BY 3.0.',
              'النص مدمج في التطبيق كما هو، من غير تعديل.',
            ],
          ),
          _Card(
            title: 'روايات ورش وقالون والدوري',
            lines: const [
              'النصوص: مجموعة quran-ws/quran-text (data/mushaf)، وهي نصوص منشورة عن مجمع الملك فهد لطباعة المصحف الشريف، ولكل رواية خطها.',
              'ورش عن نافع وقالون عن نافع بترقيم المدني الأخير (6214 آية)، والدوري عن أبي عمرو بترقيم المدني الأول (6217 آية).',
              'النص منقول كما هو من المصدر بدون تعديل؛ والألوان والتجويد والترجمة تظهر مع رواية حفص فقط لأنها على نصها.',
              'المجموعة تذكر رخصة CC BY 4.0 للعمل مع إعفاء من الإسناد داخل المنتج، وأن نص المصحف نفسه تحت شروط مجمع الملك فهد. التطبيق مجاني بلا إعلانات ولا مشتريات؛ ولو اعترض صاحب حق يُحذف النص في تحديث.',
            ],
          ),
          _Card(
            title: 'التجويد الملوَّن',
            lines: const [
              'النص: api.quran.com — نسخة uthmani_tajweed، وهي نفس رسم المصحف العثماني (حفص) المستخدم في التطبيق، 6236 آية.',
              'الألوان على قواعد التجويد المتعارف عليها في المصاحف الملوَّنة: المدود، القلقلة، الإخفاء، الإدغام، الإقلاب، الغنة، همزة الوصل واللام الشمسية.',
              'التلوين بيظهر بمفتاح «التجويد الملوَّن» في شاشة قراءة السورة، والنص العادي هو الأصل.',
            ],
          ),
          _Card(
            title: 'ترجمة معاني القرآن (الإنجليزية)',
            lines: const [
              'المترجم: محمد مارمادوك بيكثال، ت 1936م — الترجمة ملك عام.',
              'النص من alquran.cloud (edition en.pickthall).',
              'الترجمة بتظهر بوصفها ترجمة معانٍ، مش نص القرآن، وفيه تنبيه على الشاشة.',
            ],
          ),
          _Card(
            title: 'التلاوات والإذاعات',
            lines: const [
              'التلاوات والإذاعات: mp3quran.net (خدمة بث عامة).',
              'تلاوة الحفظ آية بآية: everyayah.com.',
              'الأذان: تسجيل من ويكيميديا كومنز (CC0)، وتسجيل قصير برخصة CC BY-SA 3.0.',
            ],
          ),
          _Card(
            title: 'الأذكار والأدعية',
            lines: const [
              'المصدر: «حصن المسلم» — أسماء الأبواب ونصوصها كما هي في الأصل.',
            ],
          ),
          _Card(
            title: 'الحديث الشريف',
            lines: const [
              'الأربعون النووية والأربعون القدسية: النص من sunnah.com.',
              'رياض الصالحين — النووي، ت 676هـ / 1277م — تحقيق شعيب الأرنؤوط، مؤسسة الرسالة، بيروت، الطبعة الثالثة 1419هـ / 1998م.',
              'رياض الصالحين: النص من المكتبة الشاملة، والأصل ملك عام. التطبيق مجاني بلا إعلانات ولا مشتريات؛ ولو اعترض صاحب حق على النص يُحذف في تحديث.',
            ],
          ),
          _Card(
            title: 'تفسير الأحلام',
            lines: const [
              'الإشارات في علم العبارات — خليل بن شاهين الظاهري، ت 873هـ / 1469م.',
              'تعطير الأنام في تعبير المنام — عبد الغني النابلسي، ت 1143هـ / 1731م.',
              DreamsRepository.sourceNote,
              'النصوص منقولة كما هي، والتطبيق لا يضيف تفسيرًا من عنده.',
            ],
          ),
          _Card(
            title: 'التفسير',
            lines: const [
              'تفسير الجلالين — جلال الدين المحلي (ت 864هـ) وجلال الدين السيوطي (ت 911هـ).',
              'المصدر: المكتبة الوقفية العالمية للقرآن (QUL — qul.tarteel.ai).',
              'النص منقول كما هو، وكل مدخل مربوط بالسورة ورقم الآية من المصدر نفسه. الآيات التي لا تعليق عليها في المصدر تظهر بعلامة واضحة.',
              'تفاسير للتحميل من نفس المصدر: تفسير القرآن العظيم لابن كثير (ت 774هـ)، جامع البيان للطبري (ت 310هـ)، الجامع لأحكام القرآن للقرطبي (ت 671هـ)، معالم التنزيل للبغوي (ت 510هـ). كل واحد يُحمَّل مرة واحدة بحجمه الظاهر قبل التحميل، ويُحذف من الجهاز في أي وقت.',
            ],
          ),
          _Card(
            title: 'المكتبة',
            lines: const [
              'متن أبي شجاع المسمى الغاية والتقريب — أبو شجاع الأصفهاني، ت 593هـ / 1197م — عالم الكتب.',
              'متن العقيدة الطحاوية — الطحاوي، ت 321هـ / 933م — المكتب الإسلامي، بيروت، 1398هـ / 1978م.',
              'بلوغ المرام من أدلة الأحكام — ابن حجر العسقلاني، ت 852هـ / 1448م — دار الفلق، الرياض.',
              'عمدة الأحكام الكبرى — عبد الغني المقدسي، ت 600هـ / 1204م — مكتبة المعارف، الرياض، 1430هـ / 2009م.',
              'مختصر الشمائل المحمدية — الترمذي، ت 279هـ / 892م — المكتبة الإسلامية، عمّان.',
              LibraryRepository.sourceNote,
            ],
          ),
          _Card(
            title: 'عن التطبيق',
            lines: const [
              'التطبيق مجاني، بلا إعلانات وبلا مشتريات وبلا اشتراك وبلا حساب مستخدم.',
              'بعض النصوص مرخَّصة للاستخدام غير التجاري مع ذكر المصدر، وده أساس وجودها هنا.',
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'لو لقيت نصًّا غلط أو مصدرًا ناقصًا، بلّغنا وهنصحّحه.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontFamily: AppText.ui,
                    fontSize: 15,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(line,
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.6)),
              ),
          ],
        ),
      ),
    );
  }
}
