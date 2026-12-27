import 'package:flutter/material.dart';

/// مسار شاشة داخل قسم.
///
/// الرجوع يتدرّج طبيعيًا: من الباب إلى شبكة الأبواب، ومن السورة إلى قائمة
/// السور، ومن الكتاب إلى قائمة الكتب. ولما يوصل المستخدم لأول شاشة في القسم
/// (جذر القسم) يبقى الرجوع منها للرئيسية، وده مقامه في [HomeShell]، والتطبيق
/// لا يُغلق إلا من الرئيسية.
Route<T> noorRoute<T>(Widget page) => MaterialPageRoute<T>(
      builder: (_) => page,
    );

/// غلاف جذر الأقسام (الشاشة الرئيسية بتبويباتها).
///
/// لو المستخدم واقف على تبويب غير الرئيسية، الرجوع يرجع للرئيسية وما يقفلش
/// التطبيق؛ ولو واقف على الرئيسية، الرجوع بيقفل التطبيق زي أي تطبيق عادي.
class SectionRootBack extends StatelessWidget {
  const SectionRootBack({
    super.key,
    required this.atHome,
    required this.onBackToHome,
    required this.child,
  });

  /// هل التبويب الحالي هو الرئيسية؟
  final bool atHome;
  final VoidCallback onBackToHome;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: atHome,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        onBackToHome();
      },
      child: child,
    );
  }
}
