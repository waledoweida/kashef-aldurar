import React from 'react';

type IconProps = { size?: number };

export function Logo({ size = 52 }: IconProps) {
    return (
        <svg className="kdr-logo" width={size} height={size} viewBox="0 0 64 64" aria-hidden="true">
            <defs>
                <linearGradient id="kdrGold" x1="0" y1="0" x2="1" y2="1">
                    <stop offset="0" stopColor="#f0d79a" />
                    <stop offset="0.55" stopColor="#d3ad5c" />
                    <stop offset="1" stopColor="#a97c2c" />
                </linearGradient>
            </defs>
            <rect x="1.2" y="1.2" width="61.6" height="61.6" rx="15" fill="#0b3b2e" stroke="url(#kdrGold)" strokeWidth="1.4" />
            <path d="M33.9 7.6a4.6 4.6 0 1 0 0 9.2 3.7 3.7 0 0 1 0-9.2z" fill="url(#kdrGold)" />
            <path
                d="M18.5 50.5V30.8c0-7.6 6-13.9 13.5-13.9s13.5 6.3 13.5 13.9v19.7"
                fill="none"
                stroke="url(#kdrGold)"
                strokeWidth="2.1"
                strokeLinecap="round"
            />
            <path
                d="M23 50.5V31c0-5.2 4-9.4 9-9.4s9 4.2 9 9.4v19.5"
                fill="none"
                stroke="url(#kdrGold)"
                strokeWidth="1"
                opacity="0.55"
            />
            <path
                d="M25.6 38.6c2.6-1.4 5-1.4 6.4 0 1.4-1.4 3.8-1.4 6.4 0v9.4c-2.6-1.4-5-1.4-6.4 0-1.4-1.4-3.8-1.4-6.4 0z"
                fill="url(#kdrGold)"
            />
            <path d="M32 38.9v9.1" stroke="#0b3b2e" strokeWidth="1" />
            <path d="M14 53.4h36" stroke="url(#kdrGold)" strokeWidth="2" strokeLinecap="round" />
        </svg>
    );
}

export function IconBook({ size = 20 }: IconProps) {
    return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" aria-hidden="true">
            <path d="M4 5.5A2.5 2.5 0 0 1 6.5 3H19v15H6.5A2.5 2.5 0 0 0 4 20.5z" strokeLinejoin="round" />
            <path d="M12 3v15" />
        </svg>
    );
}

export function IconMosque({ size = 20 }: IconProps) {
    return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" aria-hidden="true">
            <path d="M5 21v-8a7 7 0 0 1 14 0v8" strokeLinejoin="round" />
            <path d="M12 6c-1.2-1.3-1.2-2.7 0-4 1.2 1.3 1.2 2.7 0 4z" fill="currentColor" stroke="none" />
            <path d="M10 21v-4a2 2 0 0 1 4 0v4" />
        </svg>
    );
}

export function IconHeart({ size = 20 }: IconProps) {
    return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" aria-hidden="true">
            <path d="M12 20s-7-4.3-7-9.3A4.2 4.2 0 0 1 12 7.6 4.2 4.2 0 0 1 19 10.7c0 5-7 9.3-7 9.3z" strokeLinejoin="round" />
        </svg>
    );
}

export function IconBeads({ size = 20 }: IconProps) {
    return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.6" aria-hidden="true">
            <circle cx="12" cy="5" r="1.8" />
            <circle cx="17.5" cy="8" r="1.8" />
            <circle cx="19" cy="14" r="1.8" />
            <circle cx="14.5" cy="19" r="1.8" />
            <circle cx="8.5" cy="19" r="1.8" />
            <circle cx="4.5" cy="14" r="1.8" />
            <circle cx="6.5" cy="8" r="1.8" />
        </svg>
    );
}

export function IconCalc({ size = 20 }: IconProps) {
    return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" aria-hidden="true">
            <rect x="4" y="3" width="16" height="18" rx="2.5" />
            <path d="M8 7h8" />
            <path d="M8 12h2M14 12h2M8 16h2M14 16h2" strokeLinecap="round" />
        </svg>
    );
}

export function IconGear({ size = 20 }: IconProps) {
    return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" aria-hidden="true">
            <circle cx="12" cy="12" r="3" />
            <path d="M12 3v2.2M12 18.8V21M4.2 7.5l1.9 1.1M17.9 15.4l1.9 1.1M4.2 16.5l1.9-1.1M17.9 8.6l1.9-1.1" strokeLinecap="round" />
        </svg>
    );
}

export function IconSearch({ size = 18 }: IconProps) {
    return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" aria-hidden="true">
            <circle cx="11" cy="11" r="6.5" />
            <path d="M16 16l4 4" strokeLinecap="round" />
        </svg>
    );
}

export function IconBack({ size = 16 }: IconProps) {
    return (
        <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden="true">
            <path d="M9 6l6 6-6 6" strokeLinecap="round" strokeLinejoin="round" />
        </svg>
    );
}
