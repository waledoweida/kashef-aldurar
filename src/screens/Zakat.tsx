import React, { useState } from 'react';
import { Link } from '@instinct/files';
import { ar } from '../lib/store';
import { IconBack } from '../components/Icons';

const NISAB_GOLD_GRAMS = 85;
const NISAB_SILVER_GRAMS = 595;
const RATE = 0.025;

function toNumber(value: string): number {
    const cleaned = value.replace(/[^\d.]/g, '');
    const n = Number(cleaned);
    return Number.isFinite(n) ? n : 0;
}

function money(value: number): string {
    return `${ar(value.toLocaleString('en-US', { maximumFractionDigits: 2 }))} جنيه`;
}

export function ZakatScreen() {
    const [cash, setCash] = useState('');
    const [gold, setGold] = useState('');
    const [goldPrice, setGoldPrice] = useState('');
    const [silver, setSilver] = useState('');
    const [silverPrice, setSilverPrice] = useState('');
    const [trade, setTrade] = useState('');
    const [owed, setOwed] = useState('');
    const [debts, setDebts] = useState('');

    const goldValue = toNumber(gold) * toNumber(goldPrice);
    const silverValue = toNumber(silver) * toNumber(silverPrice);
    const assets = toNumber(cash) + goldValue + silverValue + toNumber(trade) + toNumber(owed);
    const net = assets - toNumber(debts);
    const goldNisab = NISAB_GOLD_GRAMS * toNumber(goldPrice);
    const silverNisab = NISAB_SILVER_GRAMS * toNumber(silverPrice);
    const nisab = goldPrice ? goldNisab : silverPrice ? silverNisab : 0;
    const due = nisab > 0 && net >= nisab ? net * RATE : 0;

    return (
        <div className="kdr-inner">
            <div className="kdr-card">
                <div className="kdr-card-title">حاسبة الزكاة</div>
                <p className="kdr-muted" style={{ marginTop: -4 }}>
                    زكاة المال 2.5% لو المال بلغ النصاب وعدّى عليه سنة قمرية. النصاب 85 جرام ذهب أو 595 جرام فضة.
                </p>

                <div className="kdr-field">
                    <label htmlFor="kdr-cash">نقد ومدخرات (جنيه)</label>
                    <input id="kdr-cash" className="kdr-input" inputMode="decimal" value={cash} onChange={(e) => setCash(e.target.value)} placeholder="0" />
                </div>
                <div className="kdr-field">
                    <label htmlFor="kdr-trade">بضاعة وأسهم (جنيه)</label>
                    <input id="kdr-trade" className="kdr-input" inputMode="decimal" value={trade} onChange={(e) => setTrade(e.target.value)} placeholder="0" />
                </div>
                <div className="kdr-field">
                    <label htmlFor="kdr-owed">فلوس ليك عند الناس (جنيه)</label>
                    <input id="kdr-owed" className="kdr-input" inputMode="decimal" value={owed} onChange={(e) => setOwed(e.target.value)} placeholder="0" />
                </div>
                <div className="kdr-field">
                    <label htmlFor="kdr-debts">ديون عليك (جنيه)</label>
                    <input id="kdr-debts" className="kdr-input" inputMode="decimal" value={debts} onChange={(e) => setDebts(e.target.value)} placeholder="0" />
                </div>
            </div>

            <div className="kdr-card">
                <div className="kdr-card-title">الذهب والفضة</div>
                <div className="kdr-field">
                    <label htmlFor="kdr-gold">وزن الذهب (جرام)</label>
                    <input id="kdr-gold" className="kdr-input" inputMode="decimal" value={gold} onChange={(e) => setGold(e.target.value)} placeholder="0" />
                </div>
                <div className="kdr-field">
                    <label htmlFor="kdr-gold-price">سعر جرام الذهب النهاردة (جنيه)</label>
                    <input
                        id="kdr-gold-price"
                        className="kdr-input"
                        inputMode="decimal"
                        value={goldPrice}
                        onChange={(e) => setGoldPrice(e.target.value)}
                        placeholder="اكتب السعر بنفسك"
                    />
                </div>
                <div className="kdr-field">
                    <label htmlFor="kdr-silver">وزن الفضة (جرام)</label>
                    <input id="kdr-silver" className="kdr-input" inputMode="decimal" value={silver} onChange={(e) => setSilver(e.target.value)} placeholder="0" />
                </div>
                <div className="kdr-field">
                    <label htmlFor="kdr-silver-price">سعر جرام الفضة (جنيه)</label>
                    <input
                        id="kdr-silver-price"
                        className="kdr-input"
                        inputMode="decimal"
                        value={silverPrice}
                        onChange={(e) => setSilverPrice(e.target.value)}
                        placeholder="اختياري"
                    />
                </div>
                <p className="kdr-muted" style={{ marginTop: 10 }}>
                    السعر مش متجاب تلقائيًا، اكتبه من عندك. الحساب بيستخدم سعر الذهب لو مكتوب، وإلا الفضة.
                </p>
            </div>

            <div className="kdr-card kdr-card-flat">
                <div className="kdr-card-title">النتيجة</div>
                <div className="kdr-stats">
                    <div className="kdr-stat">
                        <span>إجمالي الأصول</span>
                        <b>{money(assets)}</b>
                    </div>
                    <div className="kdr-stat">
                        <span>الصافي بعد الديون</span>
                        <b>{money(net > 0 ? net : 0)}</b>
                    </div>
                    <div className="kdr-stat">
                        <span>قيمة النصاب</span>
                        <b>{nisab > 0 ? money(nisab) : 'اكتب سعر الذهب'}</b>
                    </div>
                    <div className="kdr-stat">
                        <span>الزكاة الواجبة (2.5%)</span>
                        <b style={{ color: due > 0 ? '#8a6b1f' : undefined }}>{due > 0 ? money(due) : 'لا تجب'}</b>
                    </div>
                </div>
                {nisab > 0 && net < nisab && (
                    <p className="kdr-muted" style={{ marginTop: 8 }}>
                        الصافي أقل من النصاب، فمفيش زكاة على الأرقام دي.
                    </p>
                )}
                <p className="kdr-muted" style={{ marginTop: 8 }}>
                    الحساب تقريبي ومش بديل عن سؤال أهل العلم في حالتك، خصوصًا في الديون والحلي المستعمل.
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
