// src/utils/analytics.js
export function toNumber(x) {
  const n = Number(x);
  return Number.isFinite(n) ? n : 0;
}

export function sumBy(transactions, key) {
  return transactions.reduce((acc, t) => acc + toNumber(t?.[key]), 0);
}

export function groupSumBy(transactions, groupKey, valueKey) {
  const map = new Map();
  for (const t of transactions) {
    const k = String(t?.[groupKey] ?? "UNKNOWN");
    const v = toNumber(t?.[valueKey]);
    map.set(k, (map.get(k) ?? 0) + v);
  }
  return Array.from(map.entries())
    .map(([label, value]) => ({ label, value }))
    .sort((a, b) => b.value - a.value);
}

function monthKey(isoDate) {
  if (!isoDate) return "UNKNOWN";
  const s = String(isoDate);
  const m = s.match(/^(\d{4}-\d{2})/);
  return m ? m[1] : "UNKNOWN";
}

export function groupCo2ByMonth(transactions) {
  const map = new Map();
  for (const t of transactions) {
    const k = monthKey(t?.createdAt);
    const v = toNumber(t?.carbonKg);
    map.set(k, (map.get(k) ?? 0) + v);
  }
  return Array.from(map.entries())
    .map(([label, value]) => ({ label, value }))
    .sort((a, b) => a.label.localeCompare(b.label));
}
