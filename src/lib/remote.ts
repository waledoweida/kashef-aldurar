// قفل التطبيق عن بعد.
//
// الشكل اللي السيرفر بيرجّعه (JSON صغير، بيتقرأ أول ما التطبيق يفتح):
// {
//   "closed": true,
//   "image": "https://.../lock.jpg",   // الصورة اللي بتظهر لوحدها
//   "message": "التطبيق متوقف مؤقتًا",  // اختياري
//   "updatedAt": "2026-12-05T12:00:00Z" // اختياري
// }
//
// لحد ما الحساب يظبط، REMOTE_CONFIG_URL فاضي: التطبيق بيستخدم حالة القفل المحلية
// اللي بتتحكم فيها من لوحة التحكم على الجهاز. أول ما تحط اللينك هنا (أو في
// REMOTE_CONFIG_URL) القفل هيشتغل لكل اللي يفتح التطبيق.

export const REMOTE_CONFIG_URL = '';

export type RemoteConfig = {
    closed: boolean;
    image?: string;
    message?: string;
    updatedAt?: string;
};

export type RemoteState = {
    config: RemoteConfig | null;
    source: 'remote' | 'none';
    error?: string;
};

function withTimeout(ms: number): { signal: AbortSignal; done: () => void } {
    const controller = new AbortController();
    const id = window.setTimeout(() => controller.abort(), ms);
    return { signal: controller.signal, done: () => window.clearTimeout(id) };
}

/** بيقرأ ملف الإعدادات من السيرفر. بيرجع null لو مفيش سيرفر متوصل أو القراءة فشلت. */
export async function loadRemoteConfig(url = REMOTE_CONFIG_URL, timeoutMs = 3500): Promise<RemoteState> {
    if (!url) return { config: null, source: 'none' };
    const { signal, done } = withTimeout(timeoutMs);
    try {
        const response = await fetch(url, { signal, cache: 'no-store' });
        if (!response.ok) return { config: null, source: 'none', error: `HTTP ${response.status}` };
        const data = (await response.json()) as Partial<RemoteConfig>;
        const config: RemoteConfig = {
            closed: Boolean(data.closed),
            image: typeof data.image === 'string' ? data.image : undefined,
            message: typeof data.message === 'string' ? data.message : undefined,
            updatedAt: typeof data.updatedAt === 'string' ? data.updatedAt : undefined,
        };
        return { config, source: 'remote' };
    } catch (error) {
        return { config: null, source: 'none', error: error instanceof Error ? error.message : 'unknown' };
    } finally {
        done();
    }
}

/**
 * الصفحة مش بتعرض صور من مواقع تانية مباشرة، فبنجيب الصورة كـ blob ونعرضها من الجهاز.
 * لو الفتح فشل، بنرجع باللينك زي ما هو.
 */
export async function resolveLockImage(url?: string): Promise<string | undefined> {
    if (!url) return undefined;
    if (url.startsWith('data:') || url.startsWith('blob:')) return url;
    try {
        const response = await fetch(url, { cache: 'no-store' });
        if (!response.ok) return url;
        const blob = await response.blob();
        return URL.createObjectURL(blob);
    } catch {
        return url;
    }
}

// صورة القفل المختارة من الجهاز (للمعاينة في الجلسة الحالية بس).
let sessionLockImage: string | undefined;

export function setSessionLockImage(url?: string) {
    sessionLockImage = url;
}

export function getSessionLockImage(): string | undefined {
    return sessionLockImage;
}
