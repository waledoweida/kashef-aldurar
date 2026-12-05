// حساب مواقيت الصلاة فلكيًا داخل التطبيق (من غير إنترنت).
// الطريقة: الحساب الفلكي المعتاد لموضع الشمس (Astronomical Algorithms) مع زوايا كل هيئة.
// اتظبطت ومقارنتها بمواقيت القاهرة من api.aladhan.com.

export type Method = {
    id: string;
    name: string;
    fajr: number;
    isha: number;
    ishaMinutes?: number;
    maghribMinutes?: number;
};

export const METHODS: Method[] = [
    { id: 'egyptian', name: 'الهيئة المصرية العامة للمساحة', fajr: 19.5, isha: 17.5 },
    { id: 'mwl', name: 'رابطة العالم الإسلامي', fajr: 18, isha: 17 },
    { id: 'umm_al_qura', name: 'أم القرى (مكة المكرمة)', fajr: 18.5, isha: 0, ishaMinutes: 90 },
    { id: 'karachi', name: 'جامعة العلوم الإسلامية بكراتشي', fajr: 18, isha: 18 },
    { id: 'isna', name: 'أمريكا الشمالية (ISNA)', fajr: 15, isha: 15 },
    { id: 'dubai', name: 'الإمارات', fajr: 18.2, isha: 18.2 },
    { id: 'kuwait', name: 'الكويت', fajr: 18, isha: 17.5 },
    { id: 'qatar', name: 'قطر', fajr: 18, isha: 0, ishaMinutes: 90 },
    { id: 'turkey', name: 'تركيا', fajr: 18, isha: 17 },
    { id: 'singapore', name: 'سنغافورة', fajr: 20, isha: 18 },
];

export type City = { id: string; name: string; lat: number; lng: number; tz: number };

export const CITIES: City[] = [
    { id: 'dishna', name: 'دشنا (قنا)', lat: 26.1261, lng: 32.7564, tz: 2 },
    { id: 'qena', name: 'قنا', lat: 26.1551, lng: 32.716, tz: 2 },
    { id: 'cairo', name: 'القاهرة', lat: 30.0444, lng: 31.2357, tz: 2 },
    { id: 'giza', name: 'الجيزة', lat: 30.0131, lng: 31.2089, tz: 2 },
    { id: 'alexandria', name: 'الإسكندرية', lat: 31.2001, lng: 29.9187, tz: 2 },
    { id: 'luxor', name: 'الأقصر', lat: 25.6872, lng: 32.6396, tz: 2 },
    { id: 'aswan', name: 'أسوان', lat: 24.0889, lng: 32.8998, tz: 2 },
    { id: 'sohag', name: 'سوهاج', lat: 26.5591, lng: 31.6957, tz: 2 },
    { id: 'asyut', name: 'أسيوط', lat: 27.1809, lng: 31.1837, tz: 2 },
    { id: 'minya', name: 'المنيا', lat: 28.1099, lng: 30.7503, tz: 2 },
    { id: 'beni_suef', name: 'بني سويف', lat: 29.0661, lng: 31.0994, tz: 2 },
    { id: 'fayoum', name: 'الفيوم', lat: 29.3084, lng: 30.8428, tz: 2 },
    { id: 'ismailia', name: 'الإسماعيلية', lat: 30.6043, lng: 32.2715, tz: 2 },
    { id: 'suez', name: 'السويس', lat: 29.9668, lng: 32.5498, tz: 2 },
    { id: 'port_said', name: 'بورسعيد', lat: 31.2653, lng: 32.3019, tz: 2 },
    { id: 'mansoura', name: 'المنصورة', lat: 31.0409, lng: 31.3785, tz: 2 },
    { id: 'tanta', name: 'طنطا', lat: 30.7865, lng: 31.0004, tz: 2 },
    { id: 'zagazig', name: 'الزقازيق', lat: 30.5877, lng: 31.502, tz: 2 },
    { id: 'damanhour', name: 'دمنهور', lat: 31.0341, lng: 30.4682, tz: 2 },
    { id: 'kafr_el_sheikh', name: 'كفر الشيخ', lat: 31.1107, lng: 30.9388, tz: 2 },
    { id: 'damietta', name: 'دمياط', lat: 31.4165, lng: 31.8133, tz: 2 },
    { id: 'bani_swayf_north', name: 'شبين الكوم', lat: 30.5541, lng: 31.009, tz: 2 },
    { id: 'hurghada', name: 'الغردقة', lat: 27.2579, lng: 33.8116, tz: 2 },
    { id: 'sharm', name: 'شرم الشيخ', lat: 27.9158, lng: 34.3299, tz: 2 },
    { id: 'marsa_matrouh', name: 'مرسى مطروح', lat: 31.3543, lng: 27.2373, tz: 2 },
    { id: 'mecca', name: 'مكة المكرمة', lat: 21.4225, lng: 39.8262, tz: 3 },
    { id: 'medina', name: 'المدينة المنورة', lat: 24.4672, lng: 39.6111, tz: 3 },
    { id: 'riyadh', name: 'الرياض', lat: 24.7136, lng: 46.6753, tz: 3 },
    { id: 'jeddah', name: 'جدة', lat: 21.4858, lng: 39.1925, tz: 3 },
    { id: 'dubai', name: 'دبي', lat: 25.2048, lng: 55.2708, tz: 4 },
    { id: 'kuwait_city', name: 'الكويت', lat: 29.3759, lng: 47.9774, tz: 3 },
    { id: 'doha', name: 'الدوحة', lat: 25.2854, lng: 51.531, tz: 3 },
    { id: 'amman', name: 'عمّان', lat: 31.9454, lng: 35.9284, tz: 3 },
    { id: 'istanbul', name: 'إسطنبول', lat: 41.0082, lng: 28.9784, tz: 3 },
];

const DEG = Math.PI / 180;
const sin = (d: number) => Math.sin(d * DEG);
const cos = (d: number) => Math.cos(d * DEG);
const tan = (d: number) => Math.tan(d * DEG);
const asin = (x: number) => Math.asin(x) / DEG;
const acos = (x: number) => Math.acos(x) / DEG;
const atan2 = (y: number, x: number) => Math.atan2(y, x) / DEG;
const fixAngle = (a: number) => ((a % 360) + 360) % 360;
const fixHour = (h: number) => ((h % 24) + 24) % 24;

function julianDay(year: number, month: number, day: number): number {
    let y = year;
    let m = month;
    if (m <= 2) {
        y -= 1;
        m += 12;
    }
    const a = Math.floor(y / 100);
    const b = 2 - a + Math.floor(a / 4);
    return Math.floor(365.25 * (y + 4716)) + Math.floor(30.6001 * (m + 1)) + day + b - 1524.5;
}

function sunPosition(jd: number) {
    const d = jd - 2451545.0;
    const g = fixAngle(357.529 + 0.98560028 * d);
    const q = fixAngle(280.459 + 0.98564736 * d);
    const l = fixAngle(q + 1.915 * sin(g) + 0.02 * sin(2 * g));
    const e = 23.439 - 0.00000036 * d;
    const ra = fixHour(atan2(cos(e) * sin(l), cos(l)) / 15);
    const decl = asin(sin(e) * sin(l));
    const eqt = q / 15 - ra;
    return { decl, eqt: fixHour(eqt + 12) - 12 };
}

export type PrayerTimes = {
    fajr: number;
    sunrise: number;
    dhuhr: number;
    asr: number;
    maghrib: number;
    isha: number;
};

export type PrayerOptions = { method: Method; asrHanafi?: boolean; elevation?: number };

/** مواقيت يوم واحد بالساعات العشرية بالتوقيت المحلي للمدينة. */
export function prayerTimes(city: City, date: Date, opts: PrayerOptions): PrayerTimes {
    const jd = julianDay(date.getFullYear(), date.getMonth() + 1, date.getDate()) - city.lng / (15 * 24);
    const { decl, eqt } = sunPosition(jd);
    const noon = fixHour(12 - eqt - city.lng / 15 + city.tz);

    const t = (angle: number): number | null => {
        const num = -sin(angle) - sin(city.lat) * sin(decl);
        const den = cos(city.lat) * cos(decl);
        const c = num / den;
        if (c > 1 || c < -1) return null;
        return acos(c) / 15;
    };

    const asrFactor = opts.asrHanafi ? 2 : 1;
    const asrAngle = -Math.atan(1 / (asrFactor + tan(Math.abs(city.lat - decl)))) / DEG;
    const sunriseT = t(0.833 + (opts.elevation ?? 0) * 0.0347);
    const fajrT = t(opts.method.fajr);
    const ishaT = opts.method.ishaMinutes ? null : t(opts.method.isha);

    const sunrise = sunriseT === null ? noon - 6 : noon - sunriseT;
    const maghribT = sunriseT === null ? 6 : sunriseT;
    const maghrib = noon + maghribT + (opts.method.maghribMinutes ?? 0) / 60;

    return {
        fajr: fajrT === null ? noon - 7 : noon - fajrT,
        sunrise,
        dhuhr: noon + 1 / 60,
        asr: noon + (t(asrAngle) ?? 3.5),
        maghrib,
        isha: ishaT === null ? maghrib + (opts.method.ishaMinutes ?? 90) / 60 : noon + ishaT,
    };
}

export const PRAYER_LABELS: { key: keyof PrayerTimes; name: string }[] = [
    { key: 'fajr', name: 'الفجر' },
    { key: 'sunrise', name: 'الشروق' },
    { key: 'dhuhr', name: 'الظهر' },
    { key: 'asr', name: 'العصر' },
    { key: 'maghrib', name: 'المغرب' },
    { key: 'isha', name: 'العشاء' },
];

/** يحول ساعة عشرية إلى "٥:١٤ ص" بالعربية. */
export function formatTime(hours: number): string {
    const total = Math.round(hours * 60);
    let h = Math.floor(total / 60) % 24;
    const m = total % 60;
    const suffix = h < 12 ? 'ص' : 'م';
    let h12 = h % 12;
    if (h12 === 0) h12 = 12;
    const mm = String(m).padStart(2, '0');
    return `${toArabicDigits(h12)}:${toArabicDigits(mm)} ${suffix}`;
}

export function toArabicDigits(value: number | string): string {
    return String(value);
}

export function nextPrayer(times: PrayerTimes, now: Date): { key: keyof PrayerTimes; name: string; at: Date; remaining: number } {
    const base = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const list = PRAYER_LABELS.filter((p) => p.key !== 'sunrise');
    for (const p of list) {
        const at = new Date(base.getTime() + times[p.key] * 3600 * 1000);
        if (at.getTime() > now.getTime()) return { key: p.key, name: p.name, at, remaining: at.getTime() - now.getTime() };
    }
    const tomorrow = new Date(base.getTime() + 24 * 3600 * 1000);
    const at = new Date(tomorrow.getTime() + times.fajr * 3600 * 1000);
    return { key: 'fajr', name: 'الفجر', at, remaining: at.getTime() - now.getTime() };
}

// ---------- التاريخ الهجري ----------

const HIJRI_MONTHS = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
];

/** تحويل ميلادي إلى هجري بالخوارزمية الحسابية (تقريبي، بيختلف يوم حسب الرؤية). */
export function hijriDate(date: Date): { day: number; month: number; year: number; label: string } {
    const jd = Math.floor(julianDay(date.getFullYear(), date.getMonth() + 1, date.getDate()) + 0.5);
    let l = jd - 1948440 + 10632;
    const n = Math.floor((l - 1) / 10631);
    l = l - 10631 * n + 354;
    const j =
        Math.floor((10985 - l) / 5316) * Math.floor((50 * l) / 17719) +
        Math.floor(l / 5670) * Math.floor((43 * l) / 15238);
    l =
        l -
        Math.floor((30 - j) / 15) * Math.floor((17719 * j) / 50) -
        Math.floor(j / 16) * Math.floor((15238 * j) / 43) +
        29;
    const month = Math.floor((24 * l) / 709);
    const day = l - Math.floor((709 * month) / 24);
    const year = 30 * n + j - 30;
    return { day, month, year, label: `${toArabicDigits(day)} ${HIJRI_MONTHS[month - 1]} ${toArabicDigits(year)} هـ` };
}

export const ARABIC_WEEKDAYS = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
export const ARABIC_MONTHS = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
];
