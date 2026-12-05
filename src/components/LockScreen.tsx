import React, { useEffect, useRef, useState } from 'react';
import { Logo } from './Icons';

export type LockView = { image?: string; message?: string };

/**
 * شاشة القفل: صورة لوحدها ومفيش أي حاجة تانية.
 * لو الصورة مش راضية تفتح، بنرجع لشاشة القفل البسيطة بدل ما تظهر صورة مكسورة.
 */
export function LockScreen({ image, message }: LockView) {
    const [broken, setBroken] = useState(false);
    const showImage = Boolean(image) && !broken;

    useEffect(() => {
        setBroken(false);
    }, [image]);

    if (showImage) {
        return (
            <div className="kdr-lock">
                <img
                    className="kdr-lock-img"
                    src={image}
                    alt="التطبيق متوقف مؤقتًا"
                    onError={() => setBroken(true)}
                />
            </div>
        );
    }
    return (
        <div className="kdr-lock kdr-lock-plain">
            <div className="kdr-lock-box">
                <Logo size={64} />
                <div className="kdr-lock-title">{message || 'التطبيق متوقف مؤقتًا'}</div>
                <div className="kdr-lock-note">هنرجّعه يشتغل قريب إن شاء الله.</div>
            </div>
        </div>
    );
}
