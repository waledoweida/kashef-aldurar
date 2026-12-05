import React, { useMemo } from 'react';
import { Link, useFileContext } from '@instinct/files';
import { useSettings } from '../lib/settings';
import { ar, bumpCounts, EMPTY_COUNTS, formatRemaining, SalawatCounts, todayKey, useNow, useSetting } from '../lib/store';
import { ARABIC_WEEKDAYS, ARABIC_MONTHS, formatTime, hijriDate, nextPrayer, prayerTimes } from '../lib/prayer';
import { IconBeads, IconBook, IconCalc, IconGear, IconHeart, IconMosque } from '../components/Icons';

export function Home() {
    const { settings, city, method } = useSettings();
    const { isOwnerUser } = useFileContext();
    const now = useNow();
    const [counts, setCounts, countsReady] = useSetting<SalawatCounts>('kdr.counts.v1', EMPTY_COUNTS);

    const dayKey = todayKey(now);
    const times = useMemo(
        () => prayerTimes(city, new Date(now.getFullYear(), now.getMonth(), now.getDate()), { method, asrHanafi: settings.asrHanafi }),
        [city.id, method.id, settings.asrHanafi, dayKey],
    );
    const next = nextPrayer(times, now);
    const hijri = hijriDate(now);
    const today = counts.days[todayKey(now)] ?? 0;

    const tiles = [
        {
            key: 'prayer',
            to: '/prayer',
            name: 'المواقيت والأذان',
            note: `${city.name} · ${formatTime(times[next.key])}`,
            icon: <IconMosque />,
        },
        {
            key: 'quran',
            to: '/quran',
            name: 'المصحف',
            note: '114 سورة بالرسم العثماني',
            icon: <IconBook />,
        },
        {
            key: 'salawat',
            to: '/salawat',
            name: 'الصلاة على النبي',
            note: `النهاردة ${ar(today)} · مليونية الصلاة`,
            icon: <IconHeart />,
        },
        {
            key: 'azkar',
            to: '/azkar',
            name: 'الأذكار',
            note: 'صباح ومساء وصلاة ونوم',
            icon: <IconBeads />,
        },
        {
            key: 'zakat',
            to: '/zakat',
            name: 'حاسبة الزكاة',
            note: 'زكاة المال والذهب',
            icon: <IconCalc />,
        },
        {
            key: 'admin',
            to: '/admin',
            name: 'لوحة التحكم',
            note: 'إحصائيات وتشغيل وإيقاف',
            icon: <IconGear />,
        },
    ].filter((t) => {
        if (t.key === 'admin') return isOwnerUser;
        return settings.sections[t.key as keyof typeof settings.sections] !== false;
    });

    return (
        <div className="kdr-inner">
            <div className="kdr-hero">
                <div className="kdr-hero-top">
                    <div>
                        <div className="kdr-hero-label">الصلاة الجاية</div>
                        <div className="kdr-hero-prayer">{next.name}</div>
                    </div>
                    <div style={{ textAlign: 'end' }}>
                        <div className="kdr-hero-label">الوقت</div>
                        <div className="kdr-hero-time">{formatTime(times[next.key])}</div>
                    </div>
                </div>
                <div className="kdr-countdown">
                    فاضل <b>{formatRemaining(next.remaining)}</b>
                </div>
                <div className="kdr-hero-foot">
                    <span>{city.name}</span>
                    <span>
                        {ARABIC_WEEKDAYS[now.getDay()]} {ar(now.getDate())} {ARABIC_MONTHS[now.getMonth()]}
                    </span>
                    <span>{hijri.label}</span>
                </div>
            </div>

            <div className="kdr-grid">
                {tiles.map((tile) => (
                    <Link key={tile.key} to={tile.to} className="kdr-tile">
                        <span className="kdr-tile-icon">{tile.icon}</span>
                        <span className="kdr-tile-name">{tile.name}</span>
                        <span className="kdr-tile-note">{tile.note}</span>
                    </Link>
                ))}
            </div>

            {settings.sections.salawat !== false && (
                <div className="kdr-card" style={{ textAlign: 'center' }}>
                    <div className="kdr-card-title" style={{ justifyContent: 'center' }}>
                        صلِّ على النبي ﷺ
                    </div>
                    <button
                        type="button"
                        className="kdr-tap"
                        style={{ minHeight: 120 }}
                        onClick={() => {
                            if (countsReady) setCounts(bumpCounts(counts, 1));
                        }}
                    >
                        <span className="kdr-tap-count">{ar(counts.total)}</span>
                        <span className="kdr-tap-hint">دوس هنا لكل صلاة على النبي</span>
                    </button>
                    <p className="kdr-muted" style={{ marginTop: 8 }}>
                        المجموع كله من أول ما استخدمت التطبيق.
                    </p>
                </div>
            )}
        </div>
    );
}
