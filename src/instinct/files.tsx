/**
 * Standalone replacement for the hosted runtime package `@instinct/files`.
 * Same public surface the app uses: FileRouter, FileCard, Routes, Route,
 * Link, NavLink, useFileContext, useLocalState.
 * Hash-based routing so it also works inside a Capacitor/WebView shell.
 */
import React, { createContext, useContext, useEffect, useState } from 'react';

type FileCtx = { isOwnerUser: boolean };
const OwnerCtx = createContext<FileCtx>({ isOwnerUser: false });
const PathCtx = createContext<string>('/');

export function useFileContext(): FileCtx {
    return useContext(OwnerCtx);
}

function readPath(): string {
    const raw = window.location.hash.replace(/^#/, '');
    if (!raw) return '/';
    return raw.startsWith('/') ? raw : '/' + raw;
}

export function navigate(to: string) {
    if (readPath() !== to) window.location.hash = to;
}

export function FileRouter({ children }: { children: React.ReactNode }) {
    const [path, setPath] = useState<string>(readPath());
    useEffect(() => {
        const onHash = () => setPath(readPath());
        window.addEventListener('hashchange', onHash);
        return () => window.removeEventListener('hashchange', onHash);
    }, []);
    useEffect(() => {
        window.scrollTo(0, 0);
    }, [path]);
    return (
        <OwnerCtx.Provider value={{ isOwnerUser: false }}>
            <PathCtx.Provider value={path}>{children}</PathCtx.Provider>
        </OwnerCtx.Provider>
    );
}

export function Routes({ children }: { children: React.ReactNode }) {
    const path = readPathFromContext();
    const routes = React.Children.toArray(children) as Array<{ props: { path: string; element: React.ReactNode } }>;
    const match = routes.find((r) => r.props.path === path) || routes.find((r) => r.props.path === '*');
    return <>{match ? match.props.element : null}</>;
}

function readPathFromContext() {
    return useContext(PathCtx);
}

export function Route(_props: { path: string; element: React.ReactNode }) {
    return null;
}

export function Link({
    to,
    children,
    onClick,
    ...rest
}: {
    to: string;
    children?: React.ReactNode;
    onClick?: (e: React.MouseEvent<HTMLAnchorElement>) => void;
    [key: string]: unknown;
}) {
    return (
        <a
            href={'#' + to}
            onClick={(e) => {
                e.preventDefault();
                if (onClick) onClick(e);
                navigate(to);
            }}
            {...rest}
        >
            {children}
        </a>
    );
}

export function NavLink({
    to,
    end,
    className,
    children,
    ...rest
}: {
    to: string;
    end?: boolean;
    className?: string;
    children?: React.ReactNode;
    [key: string]: unknown;
}) {
    const path = useContext(PathCtx);
    const active = end ? path === to : path === to || path.startsWith(to + '/');
    const cls = [className, active ? 'is-active' : ''].filter(Boolean).join(' ');
    return (
        <a
            href={'#' + to}
            className={cls}
            onClick={(e) => {
                e.preventDefault();
                navigate(to);
            }}
            {...rest}
        >
            {children}
        </a>
    );
}

export function FileCard({
    children,
    lang,
    dir,
    ...rest
}: {
    children?: React.ReactNode;
    lang?: string;
    dir?: string;
    [key: string]: unknown;
}) {
    return (
        <div className="kdr-file-card" lang={lang} dir={dir} {...rest}>
            {children}
        </div>
    );
}

/** [value, setValue, ready] backed by localStorage. */
export function useLocalState<T>(key: string, initial: T): [T, (value: T) => void, boolean] {
    const [value, setValue] = useState<T>(initial);
    const [ready, setReady] = useState(false);
    useEffect(() => {
        try {
            const raw = window.localStorage.getItem(key);
            if (raw !== null) setValue(JSON.parse(raw) as T);
        } catch {
            /* ignore corrupted values */
        }
        setReady(true);
    }, [key]);
    const set = (next: T) => {
        setValue(next);
        try {
            window.localStorage.setItem(key, JSON.stringify(next));
        } catch {
            /* storage full or blocked */
        }
    };
    return [value, set, ready];
}
