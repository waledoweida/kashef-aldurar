"""يولّد assets/data/pages.json (بداية كل صفحة وكل جزء في مصحف المدينة) من ملف Tanzil الأصلي.

المصدر: third_party/tanzil/quran-data.xml (Tanzil.net، رخصة CC-BY)، قسم <pages> (604 صفحة، ترقيم
مصحف المدينة) وقسم <juzs> (30 جزء). كل صفحة = السورة والآية اللي بتبدأ بيها، منقولين زي ما هما.
التشغيل: python3 tool/gen_pages.py
"""
import json
import pathlib
import xml.etree.ElementTree as ET

root = pathlib.Path(__file__).resolve().parents[1]
meta = ET.parse(root / "third_party/tanzil/quran-data.xml").getroot()


def starts(section):
    items = sorted(meta.find(section), key=lambda e: int(e.get("index")))
    assert [int(e.get("index")) for e in items] == list(range(1, len(items) + 1))
    return [[int(e.get("sura")), int(e.get("aya"))] for e in items]


pages = starts("pages")
juzs = starts("juzs")
# أرقام المصحف المعروفة: 604 صفحة و30 جزء، وكلهم بالترتيب، ولو الملف اتغيّر غلط السكربت يقف
assert len(pages) == 604, len(pages)
assert len(juzs) == 30, len(juzs)
assert pages[0] == [1, 1] and juzs[0] == [1, 1]
assert pages == sorted(pages) and juzs == sorted(juzs)

out = root / "assets/data/pages.json"
out.write_text(
    json.dumps(
        {"source": "Tanzil Project — https://tanzil.net (CC-BY), quran-data.xml", "pages": pages, "juzs": juzs},
        separators=(",", ":"),
    )
    + "\n",
    encoding="utf-8",
)
print(f"wrote {out.relative_to(root)}: {len(pages)} pages, {len(juzs)} juzs")
