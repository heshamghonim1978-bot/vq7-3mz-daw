import 'package:flutter/material.dart';

/// طلب الانتقال إلى تبويب الرئيسية من أي شاشة داخل قسم.
///
/// الرئيسية هي جذر التطبيق؛ أي شاشة تُفتح من شبكة الأقسام أو من تبويب تكون
/// فوقها، فالرجوع منها لازم ينتهي عندها لا عند قائمة القسم ولا عند إغلاق التطبيق.
final ValueNotifier<int> homeTabRequest = ValueNotifier<int>(0);
int _homeRequests = 0;

void requestHomeTab() {
  homeTabRequest.value = ++_homeRequests;
}

/// يرجع إلى الرئيسية: يغلق كل شاشة مفتوحة فوقها ويختار تبويب الرئيسية.
void goHome(BuildContext context) {
  requestHomeTab();
  final navigator = Navigator.of(context);
  if (navigator.canPop()) {
    navigator.popUntil((route) => route.isFirst);
  }
}

/// غلاف كل شاشة تُفتح داخل قسم.
///
/// زر الرجوع وإيماءة النظام يقفلان الشاشة ثم يُكملان إلى الرئيسية، والتطبيق
/// لا يُغلق إلا من الرئيسية نفسها.
class HomeBackScope extends StatelessWidget {
  const HomeBackScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) return;
        final navigator = Navigator.of(context);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          requestHomeTab();
          if (navigator.canPop()) {
            navigator.popUntil((route) => route.isFirst);
          }
        });
      },
      child: child,
    );
  }
}

/// مسار شاشة داخل قسم: يضمن سلوك الرجوع الموحّد.
Route<T> noorRoute<T>(Widget page) => MaterialPageRoute<T>(
      builder: (_) => HomeBackScope(child: page),
    );
