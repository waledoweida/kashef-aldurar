import React, { useMemo, useState } from 'react';
import { Link } from '@instinct/files';
import { useSettings } from '../lib/settings';
import {
    ar,
    bumpCounts,
    EMPTY_COUNTS,
    monthKey,
    previousMonthKey,
    SalawatCounts,
    todayKey,
    useNow,
    useSetting,
} from '../lib/store';
import { MILLION_GOAL, SALAWAT_FORMULAS } from '../data/salawat';
import { IconBack } from '../components/Icons';

function statRow(label: string, value: number) {
    return (
        <div className="kdr-stat" key={label}>
            <span>{label}</span>
            <b>{ar(value)}</b>
        </div>
    );
}

export function SalawatScreen() {
    const now = useNow(60000);
    const [counts, setCounts, ready] = useSetting<SalawatCounts>('kdr.counts.v1', EMPTY_COUNTS);
    const [formulaId, setFormulaId, formulaReady] = useSetting<number>('kdr.formula.v1', 1);
    const [showPicker, setShowPicker] = useState(false);

    const formula = SALAWAT_FORMULAS.find((f) => f.id === formulaId) ?? SALAWAT_FORMULAS[0];
    const today = counts.days[todayKey(now)] ?? 0;
    const yesterdayDate = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1);
    const yesterday = counts.days[todayKey(yesterdayDate)] ?? 0;
    const thisMonth = counts.months[monthKey(now)] ?? 0;
    const lastMonth = counts.months[previousMonthKey(now)] ?? 0;

    const percent = useMemo(() => Math.min(100, (counts.total / MILLION_GOAL) * 100), [counts.total]);
    const remaining = Math.max(0, MILLION_GOAL - counts.total);
    const done = counts.total >= MILLION_GOAL;

    const add = (amount: number) => {
        if (ready) setCounts(bumpCounts(counts, amount));
    };

    return (
        <div className="kdr-inner">
            <div className="kdr-card">
                <div className="kdr-card-title">
                    <span>{formula.note}</span>
                    <button type="button" className="kdr-pill" onClick={() => setShowPicker((v) => !v)}>
                        {showPicker ? 'إغلاق الصيغ' : 'تغيير الصيغة'}
                    </button>
                </div>
                <div className="kdr-formula-text">{formula.text}</div>
                <p className="kdr-muted" style={{ marginTop: 8 }}>
                    {formula.source}
                </p>

                {showPicker && (
                    <div style={{ marginTop: 12 }}>
                        <p className="kdr-muted">اختار الصيغة اللي تحب تصلي بيها:</p>
                        {SALAWAT_FORMULAS.map((f) => (
                            <button
                                key={f.id}
                                type="button"
                                className={`kdr-formula${f.id === formulaId ? ' active' : ''}`}
                                onClick={() => {
                                    if (formulaReady) setFormulaId(f.id);
                                    setShowPicker(false);
                                }}
                            >
                                <span className="kdr-formula-text">{f.text}</span>
                                <span className="kdr-formula-meta">
                                    <span>{f.note}</span>
                                    <span>{f.source}</span>
                                </span>
                            </button>
                        ))}
                    </div>
                )}
            </div>

            <button type="button" className="kdr-tap" style={{ marginTop: 14 }} onClick={() => add(1)}>
                <span className="kdr-tap-count">{ar(today)}</span>
                <span className="kdr-tap-hint">ابدأ الصلاة على النبي هنا</span>
            </button>

            <div className="kdr-btn-row">
                <button type="button" className="kdr-btn ghost" onClick={() => add(10)}>
                    زوّد 10
                </button>
                <button type="button" className="kdr-btn ghost" onClick={() => add(100)}>
                    زوّد 100
                </button>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">العداد</div>
                <div className="kdr-stats">
                    {statRow('اليوم', today)}
                    {statRow('البارحة', yesterday)}
                    {statRow('هذا الشهر', thisMonth)}
                    {statRow('الشهر الماضي', lastMonth)}
                    {statRow('المجموع', counts.total)}
                </div>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">
                    <span>مليونية الصلاة على النبي</span>
                    <span className="kdr-gold-text">{ar(percent.toFixed(2))}٪</span>
                </div>
                <div className="kdr-bar">
                    <div className="kdr-bar-fill" style={{ width: `${Math.max(percent, percent > 0 ? 1 : 0)}%` }} />
                </div>
                <p className="kdr-muted">
                    {done
                        ? 'وصلت للمليون. تقبل الله.'
                        : `فاضل ${ar(remaining)} صلاة على النبي توصل للمليون.`}
                </p>
                <p className="kdr-muted" style={{ marginTop: 6 }}>
                    العدد ده محفوظ على الجهاز ده لوحده.
                </p>
            </div>

            <div style={{ marginTop: 14 }}>
                <Link to="/" className="kdr-back">
                    <IconBack /> رجوع للرئيسية
                </Link>
            </div>
        </div>
    );
}
