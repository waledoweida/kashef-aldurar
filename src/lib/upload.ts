// رفع صورة القفل.
//
// المرحلة الحالية: الصورة بتتصغّر على الجهاز وبتتعرض في الجلسة (معاينة).
// لما السيرفر يتوصل: بنحط لينك الـ endpoint في REMOTE_UPLOAD_ENDPOINT، وبيرفع
// الملف ويرجّع { url } اللي بيتحفظ في ملف الإعدادات. باقي الكود ما بيتغيرش.

export const REMOTE_UPLOAD_ENDPOINT = '';

/** بيصغّر الصورة قبل الرفع: أقصى ضلع 1080 بكسل و JPEG بجودة معقولة. */
export async function compressImage(file: File, maxSide = 1080, quality = 0.82): Promise<string> {
    const bitmap = await createImageBitmap(file);
    const scale = Math.min(1, maxSide / Math.max(bitmap.width, bitmap.height));
    const width = Math.max(1, Math.round(bitmap.width * scale));
    const height = Math.max(1, Math.round(bitmap.height * scale));
    const canvas = document.createElement('canvas');
    canvas.width = width;
    canvas.height = height;
    const ctx = canvas.getContext('2d');
    if (!ctx) throw new Error('canvas unavailable');
    ctx.drawImage(bitmap, 0, 0, width, height);
    return canvas.toDataURL('image/jpeg', quality);
}

export type UploadResult = { url: string; mode: 'local' | 'remote'; bytes: number; note: string };

function dataUrlBytes(dataUrl: string): number {
    const base64 = dataUrl.split(',')[1] ?? '';
    return Math.round((base64.length * 3) / 4);
}

export async function uploadLockImage(file: File): Promise<UploadResult> {
    const dataUrl = await compressImage(file);
    const bytes = dataUrlBytes(dataUrl);

    if (!REMOTE_UPLOAD_ENDPOINT) {
        return {
            url: dataUrl,
            mode: 'local',
            bytes,
            note: `الصورة اتظبطت (${Math.round(bytes / 1024)} كيلوبايت) وهتظهر في المعاينة. الرفع للسيرفر بيتفعّل لما الحساب يتوصل.`,
        };
    }

    const blob = await (await fetch(dataUrl)).blob();
    const response = await fetch(REMOTE_UPLOAD_ENDPOINT, {
        method: 'POST',
        headers: { 'Content-Type': 'image/jpeg' },
        body: blob,
    });
    if (!response.ok) throw new Error(`upload failed: HTTP ${response.status}`);
    const payload = (await response.json()) as { url?: string };
    if (!payload.url) throw new Error('upload returned no url');
    return { url: payload.url, mode: 'remote', bytes, note: 'الصورة اترفعت.' };
}
