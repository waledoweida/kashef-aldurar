import React, { useMemo, useRef, useState } from 'react';
import { Link } from '@instinct/files';
import { useSettings } from '../lib/settings';
import { ar, formatRemaining, useNow } from '../lib/store';
import { ARABIC_WEEKDAYS, CITIES, formatTime, hijriDate, METHODS, nextPrayer, PRAYER_LABELS, prayerTimes } from '../lib/prayer';
import { IconBack } from '../components/Icons';
import { ADHAN_SRC } from '../assets/adhan';

export function PrayerScreen() {
    const { settings, update, city, method } = useSettings();
    const now = useNow();
    const [playing, setPlaying] = useState(false);
    const audioRef = useRef<HTMLAudioElement | null>(null);

    const dayKey = now.toDateString();
    const times = useMemo(
        () => prayerTimes(city, new Date(now.getFullYear(), now.getMonth(), now.getDate()), { method, asrHanafi: settings.asrHanafi }),
        [city.id, method.id, settings.asrHanafi, dayKey],
    );
    const next = nextPrayer(times, now);
    const hijri = hijriDate(now);

    const toggleAudio = () => {
        const el = audioRef.current;
        if (!el) return;
        if (playing) {
            el.pause();
            el.currentTime = 0;
            setPlaying(false);
            return;
        }
        el.volume = 0.9;
        const play = el.play();
        if (play && typeof play.then === 'function') {
            play.then(() => setPlaying(true)).catch(() => setPlaying(false));
        } else {
            setPlaying(true);
        }
    };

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
                    <span>{ARABIC_WEEKDAYS[now.getDay()]}</span>
                    <span>{hijri.label}</span>
                </div>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">مواقيت اليوم</div>
                <div className="kdr-stats">
                    {PRAYER_LABELS.map((p) => (
                        <div className="kdr-stat" key={p.key}>
                            <span>
                                {p.name}
                                {p.key === next.key ? <span className="kdr-gold-text"> · الجاية</span> : null}
                            </span>
                            <b style={{ direction: 'ltr' }}>{formatTime(times[p.key])}</b>
                        </div>
                    ))}
                </div>
                <p className="kdr-muted" style={{ marginTop: 10 }}>
                    المواقيت محسوبة فلكيًا على إحداثيات {city.name}، بطريقة {method.name}. زاوية الفجر{' '}
                    <bdi>{method.fajr}°</bdi> وزاوية العشاء{' '}
                    {method.ishaMinutes ? <bdi>{method.ishaMinutes} دقيقة بعد المغرب</bdi> : <bdi>{method.isha}°</bdi>}.
                </p>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">الأذان</div>
                <div className="kdr-switch-row">
                    <span>تشغيل صوت الأذان</span>
                    <button
                        type="button"
                        className={`kdr-pill${settings.adhanOn ? ' on' : ''}`}
                        onClick={() => update({ adhanOn: !settings.adhanOn })}
                    >
                        {settings.adhanOn ? 'مفتوح' : 'مقفول'}
                    </button>
                </div>
                <div className="kdr-btn-row">
                    <button type="button" className="kdr-btn" onClick={toggleAudio}>
                        {playing ? 'إيقاف الأذان' : 'اسمع الأذان'}
                    </button>
                </div>
                <audio ref={audioRef} src={ADHAN_SRC} preload="none" onEnded={() => setPlaying(false)} />
                <p className="kdr-muted" style={{ marginTop: 8 }}>
                    صوت أذان كامل (2:34) من ويكيميديا كومنز بترخيص CC0. الأذان التلقائي في المواقيت محتاج نسخة الموبايل، مش شغال في
                    الصفحة دي.
                </p>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">الإعدادات</div>
                <div className="kdr-field">
                    <label htmlFor="kdr-city">المدينة</label>
                    <select
                        id="kdr-city"
                        className="kdr-select"
                        value={settings.cityId}
                        onChange={(e) => update({ cityId: e.target.value })}
                    >
                        {CITIES.map((c) => (
                            <option key={c.id} value={c.id}>
                                {c.name}
                            </option>
                        ))}
                    </select>
                </div>
                <div className="kdr-field">
                    <label htmlFor="kdr-method">طريقة الحساب</label>
                    <select
                        id="kdr-method"
                        className="kdr-select"
                        value={settings.methodId}
                        onChange={(e) => update({ methodId: e.target.value })}
                    >
                        {METHODS.map((m) => (
                            <option key={m.id} value={m.id}>
                                {m.name}
                            </option>
                        ))}
                    </select>
                </div>
                <div className="kdr-switch-row" style={{ marginTop: 8 }}>
                    <span>العصر على مذهب الحنفية</span>
                    <button
                        type="button"
                        className={`kdr-pill${settings.asrHanafi ? ' on' : ''}`}
                        onClick={() => update({ asrHanafi: !settings.asrHanafi })}
                    >
                        {settings.asrHanafi ? 'مفتوح' : 'مقفول'}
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
