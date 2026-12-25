import 'package:flutter/material.dart';

import '../core/design.dart';
import '../data/cities.dart';

/// نتيجة اختيار المدينة: مدينة، أو طلب استخدام موقع الجهاز.
class CityChoice {
  const CityChoice({this.city, required this.useDevice});

  const CityChoice.device() : city = null, useDevice = true;
  const CityChoice.city(this.city) : useDevice = false;

  final AppCity? city;
  final bool useDevice;
}

/// قائمة مدن قابلة للبحث، مع خيار استخدام موقع الجهاز في أولها.
Future<CityChoice?> showCityPicker(
  BuildContext context, {
  String? current,
}) {
  return showModalBottomSheet<CityChoice>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _CitySheet(current: current),
  );
}

class _CitySheet extends StatefulWidget {
  const _CitySheet({this.current});

  final String? current;

  @override
  State<_CitySheet> createState() => _CitySheetState();
}

class _CitySheetState extends State<_CitySheet> {
  String _query = '';

  List<AppCity> get _filtered {
    final q = _query.trim();
    if (q.isEmpty) return kCities;
    return kCities
        .where((city) => city.name.contains(q) || city.country.contains(q))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final height = MediaQuery.of(context).size.height * 0.78;
    return SizedBox(
      height: height,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text('المواقيت حسب',
                      style: TextStyle(
                          fontFamily: AppText.ui,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.pop(context, const CityChoice.device()),
                  icon: const Icon(Icons.my_location, size: 18),
                  label: const Text('موقعي',
                      style: TextStyle(fontFamily: AppText.ui)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              autofocus: false,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'ابحث عن مدينة',
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              style: const TextStyle(fontFamily: AppText.ui, fontSize: 14),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _filtered.isEmpty
                ? Center(
                    child: Text('مفيش مدينة بالاسم ده',
                        style: TextStyle(
                            fontFamily: AppText.ui, color: theme.hintColor)))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
                    itemCount: _filtered.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final city = _filtered[index];
                      final selected = city.name == widget.current;
                      return ListTile(
                        title: Text(city.name,
                            style: TextStyle(
                                fontFamily: AppText.ui,
                                fontSize: 15,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500)),
                        subtitle: Text(countryName(city.country),
                            style: theme.textTheme.bodySmall),
                        trailing: selected
                            ? Icon(Icons.check,
                                size: 18, color: theme.colorScheme.primary)
                            : null,
                        onTap: () =>
                            Navigator.pop(context, CityChoice.city(city)),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// اسم الدولة بالعربي لعرضه تحت المدينة.
String countryName(String code) {
  const names = {
    'EG': 'مصر',
    'SA': 'السعودية',
    'AE': 'الإمارات',
    'KW': 'الكويت',
    'QA': 'قطر',
    'BH': 'البحرين',
    'OM': 'عُمان',
    'JO': 'الأردن',
    'LB': 'لبنان',
    'SY': 'سوريا',
    'IQ': 'العراق',
    'LY': 'ليبيا',
    'TN': 'تونس',
    'DZ': 'الجزائر',
    'MA': 'المغرب',
    'SD': 'السودان',
    'YE': 'اليمن',
    'PS': 'فلسطين',
    'MR': 'موريتانيا',
  };
  return names[code] ?? code;
}
