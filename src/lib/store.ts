import { useEffect, useMemo, useState } from 'react';
import { useLocalState } from '@instinct/files';

export const AR_DIGITS = '٠١٢٣٤٥٦٧٨٩';

export function ar(value: number | string): string {
    if (typeof value === 'number') return value.toLocaleString('en-US');
    return value;
}

export function todayKey(d = new Date()): string {
    const m = String(d.getMonth() + 1).padStart(2, '0');
    const day = String(d.getDate()).padStart(2, '0');
    return `${d.getFullYear()}-${m}-${day}`;
}

export function monthKey(d = new Date()): string {
    const m = String(d.getMonth() + 1).padStart(2, '0');
    return `${d.getFullYear()}-${m}`;
}

export function previousMonthKey(d = new Date()): string {
    const p = new Date(d.getFullYear(), d.getMonth() - 1, 1);
    return monthKey(p);
}

/** قراءة/كتابة إعداد محفوظ على الجهاز. القيمة بترجع بعد ما التخزين يبقى جاهز. */
export function useSetting<T>(key: string, initial: T): [T, (value: T) => void, boolean] {
    const [value, setValue, saved] = useLocalState<T>(key, initial);
    const set = (next: T) => {
        if (saved.ready) setValue(next);
    };
    return [value ?? initial, set, saved.ready];
}

export type SalawatCounts = { total: number; days: Record<string, number>; months: Record<string, number> };

export const EMPTY_COUNTS: SalawatCounts = { total: 0, days: {}, months: {} };

export function bumpCounts(counts: SalawatCounts, amount = 1): SalawatCounts {
    const dk = todayKey();
    const mk = monthKey();
    const days = { ...counts.days };
    const months = { ...counts.months };
    days[dk] = (days[dk] ?? 0) + amount;
    months[mk] = (months[mk] ?? 0) + amount;
    // نحتفظ بآخر ٩٠ يوم بس عشان الحجم يفضل صغير
    const keys = Object.keys(days).sort();
    while (keys.length > 90) {
        const oldest = keys.shift();
        if (oldest) delete days[oldest];
    }
    const mkeys = Object.keys(months).sort();
    while (mkeys.length > 24) {
        const oldest = mkeys.shift();
        if (oldest) delete months[oldest];
    }
    return { total: counts.total + amount, days, months };
}

/** مؤقّت بيتحدث كل ثانية. */
export function useNow(intervalMs = 1000): Date {
    const [now, setNow] = useState(() => new Date());
    useEffect(() => {
        const id = window.setInterval(() => setNow(new Date()), intervalMs);
        return () => window.clearInterval(id);
    }, [intervalMs]);
    return now;
}

export function formatRemaining(ms: number): string {
    const total = Math.max(0, Math.floor(ms / 1000));
    const h = Math.floor(total / 3600);
    const m = Math.floor((total % 3600) / 60);
    const s = total % 60;
    const mm = String(m).padStart(2, '0');
    const ss = String(s).padStart(2, '0');
    return h > 0 ? `${ar(h)} س ${ar(mm)} د` : `${ar(mm)}:${ar(ss)}`;
}

export function normalizeArabic(text: string): string {
    return text
        .replace(/[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\uFEFF]/g, '')
        .replace(/[\u0622\u0623\u0625\u0671]/g, 'ا')
        .replace(/\u0649/g, 'ي')
        .replace(/\u0629/g, 'ه')
        .replace(/\s+/g, ' ')
        .trim();
}

export function useDebounced<T>(value: T, delay = 200): T {
    const [v, setV] = useState(value);
    useEffect(() => {
        const id = window.setTimeout(() => setV(value), delay);
        return () => window.clearTimeout(id);
    }, [value, delay]);
    return v;
}

export function useMemoList<T>(items: T[]): T[] {
    return useMemo(() => items, [items]);
}
