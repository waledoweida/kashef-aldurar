import React, { useMemo, useState } from 'react';
import { Link } from '@instinct/files';
import { ar, normalizeArabic, useDebounced, useSetting } from '../lib/store';
import { SURAHS } from '../data/quran';
import { IconBack, IconSearch } from '../components/Icons';

type LastRead = { surah: number; ayah: number };

export function QuranScreen() {
    const [openSurah, setOpenSurah] = useState<number | null>(null);
    const [query, setQuery] = useState('');
    const [lastRead, setLastRead, lastReady] = useSetting<LastRead>('kdr.lastread.v1', { surah: 1, ayah: 1 });
    const [fontSize, setFontSize, fontReady] = useSetting<number>('kdr.font.v1', 25);
    const debounced = useDebounced(query, 150);

    const list = useMemo(() => {
        const q = normalizeArabic(debounced);
        if (!q) return SURAHS;
        return SURAHS.filter((s) => normalizeArabic(s.name).includes(q) || s.en.toLowerCase().includes(debounced.toLowerCase().trim()));
    }, [debounced]);

    if (openSurah !== null) {
        const surah = SURAHS.find((s) => s.n === openSurah) ?? SURAHS[0];
        const index = SURAHS.findIndex((s) => s.n === surah.n);
        const prev = index > 0 ? SURAHS[index - 1] : null;
        const next = index < SURAHS.length - 1 ? SURAHS[index + 1] : null;
        const showBasmala = surah.n !== 1 && surah.n !== 9;

        return (
            <div className="kdr-inner">
                <div className="kdr-card">
                    <div className="kdr-reader-head">
                        <button type="button" className="kdr-back" onClick={() => setOpenSurah(null)}>
                            <IconBack /> كل السور
                        </button>
                        <div style={{ display: 'flex', gap: 6 }}>
                            <button
                                type="button"
                                className="kdr-pill"
                                onClick={() => {
                                    if (fontReady) setFontSize(Math.max(19, fontSize - 2));
                                }}
                            >
                                أ
                            </button>
                            <button
                                type="button"
                                className="kdr-pill"
                                onClick={() => {
                                    if (fontReady) setFontSize(Math.min(38, fontSize + 2));
                                }}
                            >
                                أ+
                            </button>
                        </div>
                    </div>
                    <div className="kdr-card-title" style={{ justifyContent: 'center', marginTop: 10 }}>
                        سورة {surah.name}
                    </div>
                    <p className="kdr-muted" style={{ textAlign: 'center', margin: 0 }}>
                        {surah.count} آية · {surah.type === 'Meccan' ? 'مكية' : 'مدنية'}
                    </p>
                    {showBasmala && <div className="kdr-basmala">بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ</div>}
                    <div className="kdr-ayah" style={{ fontSize }}>
                        {surah.ayahs.map((text, i) => (
                            <React.Fragment key={i}>
                                <span>{text}</span>
                                <span className="kdr-ayah-num">{ar(i + 1)}</span>
                            </React.Fragment>
                        ))}
                    </div>
                    <div className="kdr-btn-row" style={{ justifyContent: 'space-between' }}>
                        <button
                            type="button"
                            className="kdr-btn ghost"
                            disabled={!prev}
                            onClick={() => {
                                if (prev) {
                                    setOpenSurah(prev.n);
                                    if (lastReady) setLastRead({ surah: prev.n, ayah: 1 });
                                }
                            }}
                        >
                            السورة السابقة
                        </button>
                        <button
                            type="button"
                            className="kdr-btn ghost"
                            disabled={!next}
                            onClick={() => {
                                if (next) {
                                    setOpenSurah(next.n);
                                    if (lastReady) setLastRead({ surah: next.n, ayah: 1 });
                                }
                            }}
                        >
                            السورة التالية
                        </button>
                    </div>
                </div>
                <div style={{ marginTop: 14 }}>
                    <Link to="/" className="kdr-back">
                        <IconBack /> رجوع للرئيسية
                    </Link>
                </div>
            </div>
        );
    }

    const last = SURAHS.find((s) => s.n === lastRead.surah) ?? SURAHS[0];

    return (
        <div className="kdr-inner">
            <div className="kdr-card">
                <button
                    type="button"
                    className="kdr-row"
                    style={{ borderBottom: 0 }}
                    onClick={() => {
                        setOpenSurah(last.n);
                    }}
                >
                    <span className="kdr-num">{ar(last.n)}</span>
                    <span className="kdr-row-main">
                        <span className="kdr-row-title">كمّل من سورة {last.name}</span>
                        <span className="kdr-row-sub">آخر سورة فتحتها</span>
                    </span>
                </button>
                <div className="kdr-field" style={{ marginTop: 4 }}>
                    <label htmlFor="kdr-quran-search">دور على سورة</label>
                    <div style={{ position: 'relative' }}>
                        <input
                            id="kdr-quran-search"
                            className="kdr-input"
                            value={query}
                            placeholder="اسم السورة بالعربي أو بالإنجليزي"
                            onChange={(e) => setQuery(e.target.value)}
                        />
                    </div>
                </div>
                {query ? (
                    <p className="kdr-muted" style={{ marginTop: 6 }}>
                        <IconSearch /> {ar(list.length)} نتيجة
                    </p>
                ) : null}
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">السور</div>
                <ul className="kdr-list">
                    {list.map((s) => (
                        <li key={s.n}>
                            <button
                                type="button"
                                className="kdr-row"
                                onClick={() => {
                                    setOpenSurah(s.n);
                                    if (lastReady) setLastRead({ surah: s.n, ayah: 1 });
                                }}
                            >
                                <span className="kdr-num">{ar(s.n)}</span>
                                <span className="kdr-row-main">
                                    <span className="kdr-row-title">سورة {s.name}</span>
                                    <span className="kdr-row-sub">
                                        {s.count} آية · {s.type === 'Meccan' ? 'مكية' : 'مدنية'}
                                    </span>
                                </span>
                                <span className="kdr-muted">{s.en}</span>
                            </button>
                        </li>
                    ))}
                </ul>
                {list.length === 0 && <p className="kdr-muted">مفيش سورة بالاسم ده.</p>}
            </div>

            <p className="kdr-muted" style={{ textAlign: 'center', marginTop: 12 }}>
                نص المصحف: مشروع تنزيل (tanzil.net)، رواية حفص عن عاصم.
            </p>
        </div>
    );
}
