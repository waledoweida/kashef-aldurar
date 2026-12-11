#!/bin/bash
# بيعمل فولدر android/ من جديد ويجهّزه (نفس الخطوات في كل الـ workflows)
set -e
flutter create --platforms=android --org com.kashefaldurar --project-name kashef_aldurar . > /dev/null
rm -f test/widget_test.dart
python3 tool/configure_android.py
flutter pub get
