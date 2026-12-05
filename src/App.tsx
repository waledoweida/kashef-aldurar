import React, { useEffect, useState } from 'react';
import { FileCard, NavLink, Route, Routes } from '@instinct/files';
import { Logo } from './components/Icons';
import { LockScreen } from './components/LockScreen';
import { SettingsProvider, useSettings } from './lib/settings';
import { loadRemoteConfig, RemoteState, resolveLockImage } from './lib/remote';
import { useSetting } from './lib/store';
import { Home } from './screens/Home';
import { PrayerScreen } from './screens/Prayer';
import { QuranScreen } from './screens/Quran';
import { SalawatScreen } from './screens/Salawat';
import { AzkarScreen } from './screens/Azkar';
import { ZakatScreen } from './screens/Zakat';
import { MoreScreen } from './screens/More';
import { AdminScreen } from './screens/Admin';

function Shell() {
    const { settings } = useSettings();
    return (
        <>
            <div className="kdr-top">
                <div className="kdr-top-inner">
                    <div className="kdr-brand">
                        <Logo />
                        <div className="kdr-brand-text">
                            <div className="kdr-name">كاشف الدرر</div>
                            <div className="kdr-tag">أذكار .. طمأنينة .. وقرب من الله</div>
                        </div>
                    </div>
                    <nav className="kdr-tabs" aria-label="أقسام التطبيق">
                        <NavLink className="kdr-tab" to="/" end>
                            الرئيسية
                        </NavLink>
                        <NavLink className="kdr-tab" to="/quran">
                            المصحف
                        </NavLink>
                        <NavLink className="kdr-tab" to="/azkar">
                            الأذكار
                        </NavLink>
                        <NavLink className="kdr-tab" to="/more">
                            المزيد
                        </NavLink>
                    </nav>
                </div>
            </div>
            <Routes>
                <Route path="/" element={<Home />} />
                <Route path="/prayer" element={<PrayerScreen />} />
                <Route path="/quran" element={<QuranScreen />} />
                <Route path="/salawat" element={<SalawatScreen />} />
                <Route path="/azkar" element={<AzkarScreen />} />
                <Route path="/zakat" element={<ZakatScreen />} />
                <Route path="/more" element={<MoreScreen />} />
                <Route path="/admin" element={<AdminScreen />} />
                <Route path="/lock" element={<LockScreen image={settings.lockImage} message={settings.lockMessage} />} />
            </Routes>
            <div className="kdr-inner" style={{ paddingTop: 8 }}>
                <p className="kdr-muted" style={{ textAlign: 'center', fontSize: 11.5 }}>
                    نسخة تجريبية شغالة على صفحة ويب. النصوص الدينية من مصادر مذكورة في «المزيد».
                </p>
            </div>
        </>
    );
}

type LockCache = { closed: boolean; image?: string; message?: string };

/**
 * بوابة القفل.
 * - بتقرأ الحالة المحفوظة الأول، فلو التطبيق كان مقفول بيفضل مقفول حتى من غير إنترنت.
 * - بعدها بتحاول تقرأ ملف السيرفر: لو قال مفتوح، بتفتح. لو القراءة فشلت، الحالة المحفوظة هي الحاكمة.
 * - مفيش محتوى بيتعرض تحت القفل: بنرجع شاشة القفل بدل التطبيق، مش بنخفي التطبيق بـCSS.
 */
function Gate() {
    const { settings, update } = useSettings();
    const [cache, setCache, cacheReady] = useSetting<LockCache>('kdr.lock.v1', { closed: false });
    const [remote, setRemote] = useState<RemoteState | null>(null);
    const [remoteImage, setRemoteImage] = useState<string | undefined>(undefined);

    useEffect(() => {
        let alive = true;
        let objectUrl: string | undefined;

        loadRemoteConfig().then(async (state) => {
            if (!alive) return;
            setRemote(state);
            if (state.source === 'remote' && state.config) {
                if (state.config.closed) {
                    setCache({ closed: true, image: state.config.image, message: state.config.message });
                    if (state.config.image) {
                        const url = await resolveLockImage(state.config.image);
                        if (alive && url && url.startsWith('blob:')) objectUrl = url;
                        if (alive) setRemoteImage(url);
                    }
                } else {
                    setCache({ closed: false });
                }
            }
        });

        return () => {
            alive = false;
            if (objectUrl) URL.revokeObjectURL(objectUrl);
        };
    }, []);

    const remoteClosed = cacheReady && cache.closed === true;
    const remoteState = remote;

    if (remoteClosed) {
        return <LockScreen image={remoteImage ?? cache.image} message={cache.message ?? remoteState?.config?.message} />;
    }

    if (settings.stopped) {
        return (
            <div>
                <LockScreen image={settings.lockImage} message={settings.lockMessage} />
                <div className="kdr-lock-owner">
                    <button type="button" className="kdr-lock-owner-btn" onClick={() => update({ stopped: false })}>
                        فتح التطبيق (إيقاف محلي للمعاينة)
                    </button>
                </div>
            </div>
        );
    }

    return <Shell />;
}

export function App() {
    return (
        <FileCard lang="ar" dir="rtl">
            <div className="kdr-app">
                <SettingsProvider>
                    <Gate />
                </SettingsProvider>
            </div>
        </FileCard>
    );
}
