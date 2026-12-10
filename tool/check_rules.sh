#!/bin/bash
# قواعد المشروع اللي لازم تفضل متحققة في كل تعديل (بيتشغّل في check.yml).
# كل قاعدة هنا ليها سبب حصل قبل كده في تطبيقات تانية، فماتتشالش من غير قرار.
fail=0
err() { echo "::error title=rules::$*"; fail=1; }

# 1) رسم صور بفلاتر في الخلفية بيقفل التطبيق على موبايلات كتير
hits=$(grep -rnE 'toImage\(|renderFlutterWidget|takeScreenshot\(|convertFlutterSurfaceToImage' lib integration_test test \
  | grep -vE ':[0-9]+:\s*//')
[ -n "$hits" ] && err "ممنوع toImage / renderFlutterWidget / takeScreenshot: $hits"

# 2) التحديث اختياري دايمًا
hits=$(grep -rniE 'updateForce|forceUpdate|force_update|performImmediateUpdate|in_app_update' lib pubspec.yaml \
  | grep -vE ':[0-9]+:\s*//')
[ -n "$hits" ] && err "ممنوع التحديث الإجباري: $hits"

# 3) نسخة فلاتر ثابتة: مكانها pubspec.yaml بس، وكل الـ workflows بتقراها من هناك
grep -qE '^\s+flutter:\s+[0-9]+\.[0-9]+\.[0-9]+\s*$' pubspec.yaml || err "pubspec.yaml لازم يحدد environment.flutter برقم ثابت"
hits=$(grep -nE '^\s*(channel|flutter-version):' .github/workflows/*.yml)
[ -n "$hits" ] && err "الـ workflows لازم تستخدم flutter-version-file: pubspec.yaml بس: $hits"

# 4) مفاتيح التوقيع مايتحطوش في المستودع
hits=$(git ls-files | grep -iE '\.(jks|keystore)$')
[ -n "$hits" ] && err "ملفات توقيع جوه المستودع: $hits"

[ $fail -eq 0 ] && echo "rules OK"
exit $fail
