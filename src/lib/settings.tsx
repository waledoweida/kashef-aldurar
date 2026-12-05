import React, { createContext, useContext, useMemo } from 'react';
import { useSetting } from './store';
import { CITIES, City, METHODS, Method } from './prayer';

export type SectionId = 'quran' | 'prayer' | 'salawat' | 'azkar' | 'zakat';

export type Settings = {
    cityId: string;
    methodId: string;
    asrHanafi: boolean;
    adhanOn: boolean;
    fontSize: number;
    stopped: boolean;
    lockImage?: string;
    lockMessage?: string;
    sections: Record<SectionId, boolean>;
};

export const DEFAULT_SECTIONS: Record<SectionId, boolean> = {
    quran: true,
    prayer: true,
    salawat: true,
    azkar: true,
    zakat: true,
};

export const DEFAULT_SETTINGS: Settings = {
    cityId: 'dishna',
    methodId: 'egyptian',
    asrHanafi: false,
    adhanOn: true,
    fontSize: 25,
    stopped: false,
    lockImage: '',
    lockMessage: 'التطبيق متوقف مؤقتًا',
    sections: DEFAULT_SECTIONS,
};

type Ctx = {
    settings: Settings;
    update: (patch: Partial<Settings>) => void;
    city: City;
    method: Method;
    ready: boolean;
};

const SettingsContext = createContext<Ctx | null>(null);

export function SettingsProvider({ children }: { children: React.ReactNode }) {
    const [settings, setSettings, ready] = useSetting<Settings>('kdr.settings.v1', DEFAULT_SETTINGS);
    const value = useMemo<Ctx>(() => {
        const merged: Settings = { ...DEFAULT_SETTINGS, ...settings, sections: { ...DEFAULT_SECTIONS, ...(settings?.sections ?? {}) } };
        return {
            settings: merged,
            update: (patch: Partial<Settings>) => setSettings({ ...merged, ...patch }),
            city: CITIES.find((c) => c.id === merged.cityId) ?? CITIES[0],
            method: METHODS.find((m) => m.id === merged.methodId) ?? METHODS[0],
            ready,
        };
    }, [settings, ready]);
    return <SettingsContext.Provider value={value}>{children}</SettingsContext.Provider>;
}

export function useSettings(): Ctx {
    const ctx = useContext(SettingsContext);
    if (!ctx) throw new Error('SettingsProvider is missing');
    return ctx;
}
