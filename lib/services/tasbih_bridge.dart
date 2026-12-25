import 'package:flutter/services.dart';

/// حالة المسبحة: عدّاد اليوم، الهدف، الذكر الحالي، والإجمالي الكلي.
class TasbihState {
  const TasbihState({
    required this.count,
    required this.goal,
    required this.phrase,
    required this.lifetime,
  });

  final int count;
  final int goal;
  final String phrase;
  final int lifetime;

  TasbihState copyWith({int? count, int? goal, String? phrase, int? lifetime}) {
    return TasbihState(
      count: count ?? this.count,
      goal: goal ?? this.goal,
      phrase: phrase ?? this.phrase,
      lifetime: lifetime ?? this.lifetime,
    );
  }
}

/// جسر بين التطبيق وأداة الشاشة الرئيسية.
///
/// الحالة محفوظة في مكان واحد على الجهاز، والتطبيق والأداة بيقرأوا ويكتبوا
/// فيه، فمستحيل يبقى فيه عدّادين مختلفين. لو القناة غير متاحة (اختبارات أو
/// منصة تانية) التطبيق بيرجع لتخزينه المحلي العادي ويكمل شغل.
class TasbihBridge {
  TasbihBridge._();

  static const MethodChannel _channel = MethodChannel('eg.noorquran/tasbih');

  static Future<TasbihState?> read() async {
    try {
      final raw = await _channel.invokeMethod<Object?>('read');
      if (raw is! Map) return null;
      return TasbihState(
        count: (raw['count'] as num?)?.toInt() ?? 0,
        goal: (raw['goal'] as num?)?.toInt() ?? 33,
        phrase: (raw['phrase'] as String?) ?? '',
        lifetime: (raw['lifetime'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(TasbihState state) async {
    try {
      await _channel.invokeMethod<Object?>('write', <String, Object?>{
        'count': state.count,
        'goal': state.goal,
        'phrase': state.phrase,
        'lifetime': state.lifetime,
      });
    } catch (_) {
      // مفيش أداة على المنصة دي — العدّاد بيكمل في التطبيق.
    }
  }

  /// هل اتفتح التطبيق من أداة الشاشة الرئيسية وطلب شاشة المسبحة؟
  static Future<bool> takePendingOpen() async {
    try {
      final value = await _channel.invokeMethod<bool>('takePendingOpen');
      return value ?? false;
    } catch (_) {
      return false;
    }
  }
}
