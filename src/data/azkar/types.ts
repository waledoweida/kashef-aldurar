// نصوص الأذكار: حصن المسلم (hisnmuslim.com) — تُعرض كما هي بنصها وتكرارها.
export type Zikr = { text: string; repeat: number; from: string };
export type AzkarSection = { id: string; title: string; note: string; items: Zikr[] };
