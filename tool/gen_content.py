#!/usr/bin/env python3
"""يحوّل نص منقول من مصدر موثّق (Markdown بسيط) لملف بيانات المحتوى في assets/data.

السكربت ده مابيكتبش ولا بيصلّح أي نص: بينقل اللي في الملف زي ما هو بالظبط، حرف حرف.
النص نفسه لازم يتنقل من المصدر بالحرف والتشكيل، ويتراجع من صاحب المشروع قبل الدمج في main.

شكل الملف:

    # عنوان الباب            ← باب جديد (لكتب الأبواب: hisn, nawawi, fadail, islam)
    ## عنوان العنصر           ← اختياري (زي «الحديث الأول»)
    نص الذكر أو الحديث، ممكن يبقى أكتر من سطر
    > count: 3               ← عدد التكرار (اختياري، الافتراضي 1)
    > source: رواه مسلم      ← التخريج
    > virtue: …              ← الفضل (اختياري)
    > explanation: …         ← الشرح (اختياري)
    ---                      ← آخر العنصر

لأذكار الصباح والمساء: `# morning` و`# evening` بدل عناوين الأبواب، والناتج بيبقى adhkar.json.

الاستخدام:
    python3 tool/gen_content.py source.md assets/data/hisn.json --source "حصن المسلم، ط. ..."
    python3 tool/gen_content.py adhkar.md assets/data/adhkar.json --adhkar --source "..."
"""
import argparse
import json
import sys
import unicodedata

FIELDS = {'count', 'source', 'virtue', 'explanation'}


def parse(text):
    sections = []
    item = None
    lines_buf = []

    def flush():
        nonlocal item, lines_buf
        body = '\n'.join(lines_buf).strip()
        if item is not None or body:
            if not sections:
                raise SystemExit('عنصر قبل أي باب (# عنوان)')
            it = item or {}
            if not body:
                raise SystemExit(f'عنصر من غير نص في الباب «{sections[-1]["title"]}»')
            it['text'] = body
            sec = sections[-1]
            it['id'] = f'{sec["id"]}.{len(sec["items"]) + 1}'
            sec['items'].append(it)
        item, lines_buf = None, []

    for raw in text.splitlines():
        line = raw.rstrip()
        if line.startswith('## '):
            if lines_buf:
                flush()
            item = {'title': line[3:].strip()}
        elif line.startswith('# '):
            flush()
            sections.append({'id': str(len(sections) + 1), 'title': line[2:].strip(), 'items': []})
        elif line.strip() == '---':
            flush()
        elif line.startswith('> ') and ':' in line:
            key, _, val = line[2:].partition(':')
            key = key.strip()
            if key not in FIELDS:
                raise SystemExit(f'حقل مش معروف: {key}')
            item = item or {}
            item[key] = int(val.strip()) if key == 'count' else val.strip()
        else:
            if line.strip() or lines_buf:
                lines_buf.append(line)
    flush()
    return sections


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('out')
    ap.add_argument('--source', required=True, help='اسم المصدر وطبعته')
    ap.add_argument('--adhkar', action='store_true')
    a = ap.parse_args()
    with open(a.src, encoding='utf-8') as f:
        # NFC بس: مابنغيّرش أي حرف، بس بنوحّد ترتيب التشكيل اللي ممكن يختلف بين البرامج
        text = unicodedata.normalize('NFC', f.read())
    sections = parse(text)
    if a.adhkar:
        by = {s['title']: s['items'] for s in sections}
        missing = {'morning', 'evening'} - by.keys()
        if missing:
            raise SystemExit(f'ناقص: {missing}')
        for kind in ('morning', 'evening'):
            for i, it in enumerate(by[kind], 1):
                it['id'] = str(i)
        data = {'source': a.source, 'morning': by['morning'], 'evening': by['evening']}
        n = len(by['morning']) + len(by['evening'])
    else:
        data = {'source': a.source, 'sections': sections}
        n = sum(len(s['items']) for s in sections)
    with open(a.out, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write('\n')
    print(f'{a.out}: {len(sections)} باب، {n} عنصر', file=sys.stderr)


if __name__ == '__main__':
    main()
