"""يولّد assets/data/surahs.json (فهرس السور للقرآن الكريم بالصوت) من ملف Tanzil الأصلي.

المصدر: third_party/tanzil/quran-data.xml (Tanzil.net، رخصة CC-BY). أسماء السور وعدد الآيات
ومكية ولا مدنية بتتنقل منه زي ما هي من غير تعديل، عشان مايبقاش فيه رقم مكتوب من الذاكرة.
التشغيل: python3 tool/gen_surahs.py
"""
import json
import pathlib
import xml.etree.ElementTree as ET

root = pathlib.Path(__file__).resolve().parents[1]
meta = ET.parse(root / "third_party/tanzil/quran-data.xml").getroot()

surahs = []
for s in meta.find("suras"):
    surahs.append({
        "n": int(s.get("index")),
        "ar": s.get("name"),
        "en": s.get("tname"),
        "meaning": s.get("ename"),
        "ayahs": int(s.get("ayas")),
        "type": "meccan" if s.get("type") == "Meccan" else "medinan",
    })

# نفس الأرقام المعروفة للمصحف: 114 سورة و6236 آية، ولو الملف اتغيّر غلط السكربت يقف
assert len(surahs) == 114, len(surahs)
assert [s["n"] for s in surahs] == list(range(1, 115))
assert sum(s["ayahs"] for s in surahs) == 6236

out = root / "assets/data/surahs.json"
# سورة في كل سطر: الملف يفضل صغير ويتقري بسهولة في الـ diff
lines = ",\n".join("  " + json.dumps(s, ensure_ascii=False) for s in surahs)
out.write_text(
    '{"source": "Tanzil Project — https://tanzil.net (CC-BY)",\n "surahs": [\n' + lines + "\n ]}\n",
    encoding="utf-8",
)
print(f"wrote {out.relative_to(root)}: {len(surahs)} surahs")
