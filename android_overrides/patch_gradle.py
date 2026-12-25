#!/usr/bin/env python3
"""يضبط مشروع أندرويد المولَّد (flutter create) على الإعدادات التي تحتاجها
الإشعارات: تفعيل core library desugaring (يطلبه flutter_local_notifications)
وتوحيد إصدار JVM بين Java وKotlin عند 11.

يعمل مع build.gradle.kts وbuild.gradle (Groovy) — أيًّا كان اللي Flutter بيولّده.
"""

import os
import re
import sys

APP_DIR = os.path.join('android', 'app')


def patch_app_gradle():
    kts = os.path.join(APP_DIR, 'build.gradle.kts')
    groovy = os.path.join(APP_DIR, 'build.gradle')
    if os.path.exists(kts):
        path, is_kts = kts, True
    elif os.path.exists(groovy):
        path, is_kts = groovy, False
    else:
        print('لم أجد build.gradle للتطبيق — تخطّي')
        return

    text = open(path, encoding='utf-8').read()
    if 'coreLibraryDesugaring' in text:
        print('desugaring مفعّل بالفعل')
        return

    flag = 'isCoreLibraryDesugaringEnabled = true' if is_kts else 'coreLibraryDesugaringEnabled true'
    if 'compileOptions {' in text:
        text = text.replace('compileOptions {', 'compileOptions {\n        ' + flag, 1)
    else:
        block = ('    compileOptions {\n        ' + flag +
                 '\n        sourceCompatibility = JavaVersion.VERSION_11'
                 '\n        targetCompatibility = JavaVersion.VERSION_11\n    }\n')
        text = text.replace('android {', 'android {\n' + block, 1)

    dep = ('coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")'
           if is_kts else
           "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'")
    text += '\n\ndependencies {\n    ' + dep + '\n}\n'

    open(path, 'w', encoding='utf-8').write(text)
    print('تم تفعيل desugaring في', path)


def patch_root_gradle():
    kts = os.path.join('android', 'build.gradle.kts')
    groovy = os.path.join('android', 'build.gradle')
    if os.path.exists(kts):
        path, is_kts = kts, True
    elif os.path.exists(groovy):
        path, is_kts = groovy, False
    else:
        print('لم أجد build.gradle للجذر — تخطّي')
        return

    text = open(path, encoding='utf-8').read()
    if 'jvmTarget' in text:
        print('jvmTarget مضبوط بالفعل')
        return

    if is_kts:
        text += """

subprojects {
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
        kotlinOptions {
            jvmTarget = "11"
        }
    }
}
"""
    else:
        text += """

subprojects {
    tasks.withType(org.jetbrains.kotlin.gradle.tasks.KotlinCompile).configureEach {
        kotlinOptions {
            jvmTarget = "11"
        }
    }
}
"""
    open(path, 'w', encoding='utf-8').write(text)
    print('تم توحيد jvmTarget في', path)


if __name__ == '__main__':
    if not os.path.isdir('android'):
        print('مجلد android غير موجود — تخطّي')
        sys.exit(0)
    patch_app_gradle()
    # ملاحظة: لا نلمس build.gradle الجذر — إضافة tasks.withType<KotlinCompile>
    # هناك تفشل لأن نوع Kotlin غير متاح في classpath الجذر، ولا حاجة لها
    # بعد إزالة الإضافة التي كانت تسبب اختلاف إصدار JVM.
