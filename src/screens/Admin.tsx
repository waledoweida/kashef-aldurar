import React, { useState } from 'react';
import { Link, useFileContext } from '@instinct/files';
import { useSettings } from '../lib/settings';
import { ar, EMPTY_COUNTS, SalawatCounts, useSetting } from '../lib/store';
import { REMOTE_CONFIG_URL, setSessionLockImage } from '../lib/remote';
import { uploadLockImage } from '../lib/upload';
import { SURAHS } from '../data/quran';
import { AZKAR } from '../data/azkar';
import { SALAWAT_FORMULAS } from '../data/salawat';
import { LockScreen } from '../components/LockScreen';
import { IconBack } from '../components/Icons';

const SECTION_LABELS: { id: 'quran' | 'prayer' | 'salawat' | 'azkar' | 'zakat'; name: string }[] = [
    { id: 'quran', name: 'المصحف' },
    { id: 'prayer', name: 'المواقيت والأذان' },
    { id: 'salawat', name: 'الصلاة على النبي' },
    { id: 'azkar', name: 'الأذكار' },
    { id: 'zakat', name: 'حاسبة الزكاة' },
];

const CONFIG_EXAMPLE = `{
  "closed": true,
  "image": "https://example.com/lock.jpg",
  "message": "التطبيق متوقف مؤقتًا",
  "updatedAt": "2026-12-05T12:00:00Z"
}`;

export function AdminScreen() {
    const { isOwnerUser } = useFileContext();
    const { settings, update, city, method } = useSettings();
    const [counts, setCounts, countsReady] = useSetting<SalawatCounts>('kdr.counts.v1', EMPTY_COUNTS);
    const [confirmReset, setConfirmReset] = useState(false);
    const [imageDraft, setImageDraft] = useState(settings.lockImage ?? '');
    const [messageDraft, setMessageDraft] = useState(settings.lockMessage ?? '');
    const [preview, setPreview] = useState(false);
    const [uploadNote, setUploadNote] = useState('');

    const totalAyahs = SURAHS.reduce((sum, s) => sum + s.count, 0);
    const totalAzkar = AZKAR.reduce((sum, s) => sum + s.items.length, 0);
    const activeSections = SECTION_LABELS.filter((s) => settings.sections[s.id] !== false).length;
    const remoteReady = REMOTE_CONFIG_URL !== '';

    if (!isOwnerUser) {
        return (
            <div className="kdr-inner">
                <div className="kdr-card">
                    <div className="kdr-card-title">لوحة التحكم</div>
                    <p className="kdr-muted" style={{ margin: 0 }}>
                        الصفحة دي لصاحب التطبيق بس. سجّل دخول بحسابك عشان تفتحها.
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

    if (preview) {
        return (
            <div>
                <LockScreen image={imageDraft || settings.lockImage} message={settings.lockMessage} />
                <div className="kdr-lock-owner">
                    <button type="button" className="kdr-lock-owner-btn" onClick={() => setPreview(false)}>
                        رجوع للوحة التحكم
                    </button>
                </div>
            </div>
        );
    }

    return (
        <div className="kdr-inner">
            <div className="kdr-card">
                <div className="kdr-card-title">
                    <span>لوحة التحكم</span>
                    <span className="kdr-gold-text">نسخة تجريبية</span>
                </div>
                <div className="kdr-stats">
                    <div className="kdr-stat">
                        <span>حالة التطبيق</span>
                        <b>{settings.stopped ? 'مقفول' : 'شغال'}</b>
                    </div>
                    <div className="kdr-stat">
                        <span>الأقسام المفتوحة</span>
                        <b>
                            {ar(activeSections)} من {ar(SECTION_LABELS.length)}
                        </b>
                    </div>
                    <div className="kdr-stat">
                        <span>السور والآيات</span>
                        <b>
                            {ar(SURAHS.length)} · {ar(totalAyahs)}
                        </b>
                    </div>
                    <div className="kdr-stat">
                        <span>الأذكار</span>
                        <b>{ar(totalAzkar)}</b>
                    </div>
                    <div className="kdr-stat">
                        <span>صيغ الصلاة على النبي</span>
                        <b>{ar(SALAWAT_FORMULAS.length)}</b>
                    </div>
                    <div className="kdr-stat">
                        <span>مجموع الصلاة على النبي على الجهاز</span>
                        <b>{ar(counts.total)}</b>
                    </div>
                    <div className="kdr-stat">
                        <span>المدينة وطريقة الحساب</span>
                        <b style={{ fontSize: 13 }}>
                            {city.name} · {method.name}
                        </b>
                    </div>
                </div>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">
                    <span>قفل التطبيق</span>
                    <span className="kdr-gold-text">{remoteReady ? 'قفل عن بعد' : 'قفل محلي'}</span>
                </div>
                <p className="kdr-muted" style={{ marginTop: 0 }}>
                    لما تقفل التطبيق، أي حد يفتحه بيشوف الصورة اللي تحطها لوحدها ومفيش أي حاجة تانية، ويفضل مقفول لحد ما تفتحه.
                </p>

                <div className="kdr-field">
                    <label htmlFor="kdr-lock-image">لينك صورة القفل</label>
                    <input
                        id="kdr-lock-image"
                        className="kdr-input"
                        value={imageDraft}
                        placeholder="https://.../image.jpg"
                        onChange={(e) => setImageDraft(e.target.value)}
                        dir="ltr"
                    />
                </div>
                <div className="kdr-field">
                    <label htmlFor="kdr-lock-message">رسالة تحت الصورة (اختياري)</label>
                    <input
                        id="kdr-lock-message"
                        className="kdr-input"
                        value={messageDraft}
                        placeholder="التطبيق متوقف مؤقتًا"
                        onChange={(e) => setMessageDraft(e.target.value)}
                    />
                </div>

                <div className="kdr-field">
                    <span className="kdr-muted">أو اختار صورة من جهازك (للمعاينة في الجلسة دي)</span>
                    <label className="kdr-btn ghost" htmlFor="kdr-lock-file" style={{ cursor: 'pointer' }}>
                        اختار صورة
                    </label>
                    <input
                        id="kdr-lock-file"
                        style={{ display: 'none' }}
                        type="file"
                        accept="image/*"
                        onChange={(e) => {
                            const file = e.target.files && e.target.files[0];
                            if (!file) return;
                            setUploadNote('بنجهّز الصورة…');
                            uploadLockImage(file)
                                .then((result) => {
                                    setSessionLockImage(result.url);
                                    setImageDraft(result.url);
                                    setUploadNote(result.note);
                                })
                                .catch(() => setUploadNote('الصورة مش اتقبلت. جرّب صورة تانية (JPG أو PNG).'));
                        }}
                    />
                </div>

                {uploadNote ? (
                    <p className="kdr-muted" style={{ marginTop: 8 }}>
                        {uploadNote}
                    </p>
                ) : null}
                {imageDraft && (imageDraft.startsWith('data:') || imageDraft.startsWith('blob:')) ? (
                    <img
                        src={imageDraft}
                        alt="معاينة صورة القفل"
                        style={{ marginTop: 10, width: '100%', borderRadius: 12, display: 'block' }}
                    />
                ) : null}

                <div className="kdr-btn-row">
                    <button
                        type="button"
                        className="kdr-btn ghost"
                        onClick={() => {
                            if (!imageDraft.startsWith('data:')) {
                                update({ lockImage: imageDraft.trim(), lockMessage: messageDraft.trim() });
                            }
                            setPreview(true);
                        }}
                    >
                        معاينة القفل
                    </button>
                    <button
                        type="button"
                        className="kdr-btn"
                        style={{ background: '#8a1c1c', borderColor: '#8a1c1c' }}
                        onClick={() => {
                            if (!imageDraft.startsWith('data:')) {
                                update({ lockImage: imageDraft.trim(), lockMessage: messageDraft.trim() });
                            }
                            update({ stopped: true });
                        }}
                    >
                        اقفل التطبيق دلوقتي
                    </button>
                    {settings.stopped && (
                        <button type="button" className="kdr-btn gold" onClick={() => update({ stopped: false })}>
                            افتح التطبيق
                        </button>
                    )}
                </div>

                <div className="kdr-note">
                    {remoteReady ? (
                        <>السيرفر متوصل. القفل هنا بيتبعت لكل اللي يفتح التطبيق.</>
                    ) : (
                        <>
                            لسه مفيش سيرفر متوصل، فالقفل شغال على الجهاز اللي فاتح الصفحة بس. الكود جاهز: أول ما نظبط الحساب
                            (Firebase أو Cloudflare) بنحط لينك ملف الإعدادات في مكان واحد، والقفل بيشتغل لكل المستخدمين، وصورتك
                            هي اللي هتظهر لهم.
                        </>
                    )}
                </div>

                <details style={{ marginTop: 10 }}>
                    <summary className="kdr-muted" style={{ cursor: 'pointer' }}>
                        شكل ملف الإعدادات اللي السيرفر بيرجّعه
                    </summary>
                    <pre className="kdr-code" dir="ltr">
                        {CONFIG_EXAMPLE}
                    </pre>
                </details>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">تشغيل وإيقاف الأقسام</div>
                {SECTION_LABELS.map((s) => {
                    const on = settings.sections[s.id] !== false;
                    return (
                        <div className="kdr-switch-row" key={s.id}>
                            <span>{s.name}</span>
                            <button
                                type="button"
                                className={`kdr-pill${on ? ' on' : ''}`}
                                onClick={() => update({ sections: { ...settings.sections, [s.id]: !on } })}
                            >
                                {on ? 'مفتوح' : 'مقفول'}
                            </button>
                        </div>
                    );
                })}
                <p className="kdr-muted" style={{ marginTop: 8 }}>
                    القفل بيخفي القسم من الرئيسية.
                </p>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">العداد</div>
                <div className="kdr-stats">
                    <div className="kdr-stat">
                        <span>مجموع الصلاة على النبي</span>
                        <b>{ar(counts.total)}</b>
                    </div>
                </div>
                <div className="kdr-btn-row">
                    <button
                        type="button"
                        className="kdr-btn ghost"
                        onClick={() => {
                            if (!confirmReset) {
                                setConfirmReset(true);
                                return;
                            }
                            if (countsReady) setCounts(EMPTY_COUNTS);
                            setConfirmReset(false);
                        }}
                    >
                        {confirmReset ? 'متأكد؟ دوس تاني للتصفير' : 'تصفير العداد'}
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
