import React from 'react';
import { Link } from '@instinct/files';
import { useSettings } from '../lib/settings';
import { ar } from '../lib/store';
import { SURAHS } from '../data/quran';
import { AZKAR } from '../data/azkar';
import { SALAWAT_FORMULAS } from '../data/salawat';

const totalAyahs = SURAHS.reduce((sum, s) => sum + s.count, 0);
const totalAzkar = AZKAR.reduce((sum, s) => sum + s.items.length, 0);

export function MoreScreen() {
    const { city, method } = useSettings();

    return (
        <div className="kdr-inner">
            <div className="kdr-card">
                <div className="kdr-card-title">إعدادات سريعة</div>
                <Link to="/prayer" className="kdr-row" style={{ textDecoration: 'none' }}>
                    <span className="kdr-num">1</span>
                    <span className="kdr-row-main">
                        <span className="kdr-row-title">المدينة وطريقة الحساب</span>
                        <span className="kdr-row-sub">
                            {city.name} · {method.name}
                        </span>
                    </span>
                </Link>
                <Link to="/admin" className="kdr-row" style={{ textDecoration: 'none', borderBottom: 0 }}>
                    <span className="kdr-num">2</span>
                    <span className="kdr-row-main">
                        <span className="kdr-row-title">لوحة التحكم</span>
                        <span className="kdr-row-sub">إحصائيات التطبيق وتشغيل أو إيقاف الأقسام</span>
                    </span>
                </Link>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">التطبيق فيه إيه</div>
                <div className="kdr-stats">
                    <div className="kdr-stat">
                        <span>المصحف</span>
                        <b>
                            {ar(SURAHS.length)} سورة · {ar(totalAyahs)} آية
                        </b>
                    </div>
                    <div className="kdr-stat">
                        <span>الأذكار</span>
                        <b>
                            {ar(AZKAR.length)} أقسام · {ar(totalAzkar)} ذكر
                        </b>
                    </div>
                    <div className="kdr-stat">
                        <span>صيغ الصلاة على النبي</span>
                        <b>{ar(SALAWAT_FORMULAS.length)} صيغ</b>
                    </div>
                    <div className="kdr-stat">
                        <span>المواقيت والأذان</span>
                        <b>حساب فلكي + صوت أذان</b>
                    </div>
                    <div className="kdr-stat">
                        <span>حاسبة الزكاة</span>
                        <b>ذهب وفضة ونقد</b>
                    </div>
                </div>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">مصادر النصوص</div>
                <p className="kdr-muted" style={{ margin: 0, lineHeight: 2 }}>
                    نص المصحف: مشروع تنزيل (tanzil.net) عبر alquran.cloud، رواية حفص عن عاصم بالرسم العثماني.
                    <br />
                    الأذكار: حصن المسلم (hisnmuslim.com)، بنصها وتكرارها.
                    <br />
                    صيغ الصلاة على النبي: زي ما هي في الصور اللي بعتها صاحب التطبيق، والتخريج من صفحة الإسلام سؤال وجواب
                    (islamqa.info/ar/answers/322737).
                    <br />
                    صوت الأذان: ويكيميديا كومنز، ترخيص CC0.
                    <br />
                    المواقيت: حساب فلكي داخل التطبيق، ومقارَنة بمواقيت api.aladhan.com.
                </p>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">عن التطبيق</div>
                <p className="kdr-muted" style={{ margin: 0, lineHeight: 2 }}>
                    «كاشف الدرر» — مصحف وأذان ومواقيت الصلاة، ومليونية الصلاة على النبي، وأذكار الصباح والمساء، وحاسبة زكاة.
                    النسخة اللي بتشوفها دي نسخة تجريبية شغالة على صفحة ويب بمقاس الموبايل، ومفيش فيها إشعارات ولا أذان تلقائي في
                    الميعاد لحد ما تتحول لتطبيق أندرويد.
                </p>
            </div>
        </div>
    );
}
