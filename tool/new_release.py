"""تجهيز نسخة جديدة: رقم نسخة جديد + ملف بالتغييرات + نص رسالة التحديث.

الاستخدام:
    python3 tool/new_release.py 0.2.0

بيعمل:
- يغيّر version في pubspec.yaml (رقم البناء بيتحط تلقائي من GitHub Actions).
- ينشئ release_notes/<النسخة>.md فيه: اللي اتغيّر (عربي/إنجليزي)، ونص «ما الجديد» لجوجل بلاي،
  ونص رسالة التحديث اللي بيتحط في لوحة التحكم (اختيارية دايمًا).
- يضيف سطر للنسخة في CHANGELOG.md.
بعدها: املا الملف، اعمل commit على dev، وادمج في main عشان البناء الرسمي يطلع.
"""
import datetime
import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent

if len(sys.argv) != 2 or not re.fullmatch(r"\d+\.\d+\.\d+", sys.argv[1]):
    sys.exit("usage: python3 tool/new_release.py X.Y.Z")
new = sys.argv[1]

pubspec = root / "pubspec.yaml"
text = pubspec.read_text(encoding="utf-8")
old = re.search(r"^version:\s*([0-9.]+)", text, re.M).group(1)
if tuple(map(int, new.split("."))) <= tuple(map(int, old.split("."))):
    sys.exit(f"النسخة الجديدة {new} لازم تبقى أكبر من الحالية {old}")
pubspec.write_text(re.sub(r"^version:\s*[0-9.]+", f"version: {new}", text, count=1, flags=re.M), encoding="utf-8")

notes = root / "release_notes" / f"{new}.md"
notes.parent.mkdir(exist_ok=True)
if not notes.exists():
    notes.write_text(
        f"""# كاشف الدرر {new}

## اللي اتغيّر
-

## What changed
-

## ما الجديد (جوجل بلاي، أقل من 500 حرف)
-

## رسالة التحديث (لوحة التحكم، اختيارية دايمًا)
عربي:
English:
""",
        encoding="utf-8",
    )

changelog = root / "CHANGELOG.md"
head = "# سجل التغييرات\n\n"
body = changelog.read_text(encoding="utf-8").removeprefix(head) if changelog.exists() else ""
today = datetime.date.today().isoformat()
entry = f"- **{new}** ({today}): التفاصيل في [release_notes/{new}.md](release_notes/{new}.md)\n"
changelog.write_text(head + entry + body, encoding="utf-8")

print(f"{old} → {new}\nاملا: {notes.relative_to(root)}")
