import React, { useMemo, useState } from 'react';
import { Link } from '@instinct/files';
import { ar, todayKey, useSetting } from '../lib/store';
import { AZKAR } from '../data/azkar';
import { IconBack } from '../components/Icons';

type AzkarState = { date: string; counts: Record<string, number> };

const EMPTY: AzkarState = { date: '', counts: {} };

export function AzkarScreen() {
    const [openId, setOpenId] = useState<string | null>(null);
    const [state, setState, ready] = useSetting<AzkarState>('kdr.azkar.v1', EMPTY);
    const today = todayKey();
    const counts = state.date === today ? state.counts : {};

    const setCount = (key: string, value: number) => {
        if (!ready) return;
        setState({ date: today, counts: { ...counts, [key]: value } });
    };

    const section = useMemo(() => AZKAR.find((s) => s.id === openId) ?? null, [openId]);

    if (section) {
        const doneCount = section.items.filter((item, i) => (counts[`${section.id}:${i}`] ?? 0) >= item.repeat).length;
        const percent = section.items.length ? (doneCount / section.items.length) * 100 : 0;

        return (
            <div className="kdr-inner">
                <div className="kdr-card">
                    <button type="button" className="kdr-back" onClick={() => setOpenId(null)}>
                        <IconBack /> كل الأقسام
                    </button>
                    <div className="kdr-card-title" style={{ marginTop: 8 }}>
                        <span>{section.title}</span>
                        <span className="kdr-gold-text">
                            {ar(doneCount)} / {ar(section.items.length)}
                        </span>
                    </div>
                    <p className="kdr-muted" style={{ marginTop: -4 }}>
                        {section.note}
                    </p>
                    <div className="kdr-bar">
                        <div className="kdr-bar-fill" style={{ width: `${percent}%` }} />
                    </div>
                </div>

                {section.items.map((item, i) => {
                    const key = `${section.id}:${i}`;
                    const done = counts[key] ?? 0;
                    const finished = done >= item.repeat;
                    return (
                        <div className={`kdr-zikr${finished ? ' kdr-done' : ''}`} key={key}>
                            <div className="kdr-zikr-text">{item.text}</div>
                            <div className="kdr-zikr-foot">
                                <span className="kdr-zikr-from">{item.from}</span>
                                <button
                                    type="button"
                                    className={`kdr-pill${finished ? ' on' : ''}`}
                                    onClick={() => setCount(key, finished ? 0 : done + 1)}
                                >
                                    {finished ? 'خلص ✓' : `${ar(done)} / ${ar(item.repeat)}`}
                                </button>
                            </div>
                        </div>
                    );
                })}

                <div className="kdr-btn-row">
                    <button
                        type="button"
                        className="kdr-btn ghost"
                        onClick={() => {
                            if (!ready) return;
                            const next: Record<string, number> = { ...counts };
                            section.items.forEach((item, i) => {
                                delete next[`${section.id}:${i}`];
                            });
                            setState({ date: today, counts: next });
                        }}
                    >
                        تصفير القسم
                    </button>
                </div>

                <div style={{ marginTop: 14 }}>
                    <Link to="/" className="kdr-back">
                        <IconBack /> رجوع للرئيسية
                    </Link>
                </div>
            </div>
        );
    }

    return (
        <div className="kdr-inner">
            <div className="kdr-card">
                <div className="kdr-card-title">الأذكار</div>
                <p className="kdr-muted" style={{ marginTop: -4 }}>
                    من حصن المسلم. العدّاد بيتصفّر كل يوم.
                </p>
                <ul className="kdr-list">
                    {AZKAR.map((s) => {
                        const doneCount = s.items.filter((item, i) => (counts[`${s.id}:${i}`] ?? 0) >= item.repeat).length;
                        return (
                            <li key={s.id}>
                                <button type="button" className="kdr-row" onClick={() => setOpenId(s.id)}>
                                    <span className="kdr-num">{ar(s.items.length)}</span>
                                    <span className="kdr-row-main">
                                        <span className="kdr-row-title">{s.title}</span>
                                        <span className="kdr-row-sub">{s.note}</span>
                                    </span>
                                    <span className="kdr-muted">
                                        {ar(doneCount)} / {ar(s.items.length)}
                                    </span>
                                </button>
                            </li>
                        );
                    })}
                </ul>
            </div>
            <p className="kdr-muted" style={{ textAlign: 'center', marginTop: 12 }}>
                النصوص من حصن المسلم (hisnmuslim.com) زي ما هي.
            </p>
        </div>
    );
}
