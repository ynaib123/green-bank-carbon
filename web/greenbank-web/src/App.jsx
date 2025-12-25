import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Dashboard from "./components/Dashboard";

/* ===================== CONSTANTS & HELPERS ===================== */

const INITIAL_FORM = {
  userId: 1,
  merchantCategory: "GROCERIES",
  countryCode: "MA",
  channel: "CARD",
  amount: 120.5,
  currency: "MAD",
};

const PAGE_SIZE_FIXED = 8;
const CATEGORIES = ["SHOPPING", "ENERGY", "TRANSPORT", "GROCERIES", "FOOD"];
const CHANNELS = ["ONLINE", "CARD"];

function toNumber(v) {
  const n = Number(v);
  return Number.isFinite(n) ? n : 0;
}
function fmtMoney(n) {
  const x = Number(n);
  return Number.isFinite(x) ? x.toFixed(2) : "-";
}
function fmtKg(n) {
  const x = Number(n);
  return Number.isFinite(x) ? x.toFixed(3) : "-";
}
function clamp(n, a, b) {
  const x = Number(n);
  if (!Number.isFinite(x)) return a;
  return Math.min(b, Math.max(a, x));
}
function randFloat(min, max) {
  return Math.random() * (max - min) + min;
}
function pick(arr) {
  return arr[Math.floor(Math.random() * arr.length)];
}

function useDebouncedValue(value, delay = 250) {
  const [debounced, setDebounced] = useState(value);
  useEffect(() => {
    const t = setTimeout(() => setDebounced(value), delay);
    return () => clearTimeout(t);
  }, [value, delay]);
  return debounced;
}

function useIsNarrow(breakpoint = 980) {
  const [narrow, setNarrow] = useState(() => window.innerWidth < breakpoint);
  useEffect(() => {
    const onResize = () => setNarrow(window.innerWidth < breakpoint);
    window.addEventListener("resize", onResize);
    return () => window.removeEventListener("resize", onResize);
  }, [breakpoint]);
  return narrow;
}

function downloadTextFile(filename, content, mime = "text/plain;charset=utf-8") {
  const blob = new Blob([content], { type: mime });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  URL.revokeObjectURL(url);
}

function toCSV(rows) {
  const esc = (v) => {
    const s = String(v ?? "");
    if (/[",\n]/.test(s)) return `"${s.replace(/"/g, '""')}"`;
    return s;
  };
  const header = ["id", "merchantCategory", "channel", "amount", "currency", "carbonKg"];
  const lines = [
    header.join(","),
    ...rows.map((r) =>
      [esc(r?.id), esc(r?.merchantCategory), esc(r?.channel), esc(r?.amount), esc(r?.currency), esc(r?.carbonKg)].join(
        ","
      )
    ),
  ];
  return lines.join("\n");
}

/* ===================== UI ATOMS ===================== */

function impactBadge(kg) {
  const polluting = toNumber(kg) > 0.5;
  return (
    <span
      style={{
        display: "inline-flex",
        alignItems: "center",
        gap: 8,
        padding: "5px 10px",
        borderRadius: 999,
        fontSize: 12,
        fontWeight: 800,
        background: polluting ? "rgba(255,107,107,0.12)" : "rgba(66,245,152,0.10)",
        color: polluting ? "var(--danger)" : "var(--success)",
        border: "1px solid",
        borderColor: polluting ? "rgba(255,107,107,0.30)" : "rgba(66,245,152,0.22)",
        whiteSpace: "nowrap",
      }}
      title={polluting ? "Au-dessus du seuil (0.5 kg)" : "En-dessous du seuil (0.5 kg)"}
    >
      <span
        style={{
          width: 9,
          height: 9,
          borderRadius: 99,
          background: polluting ? "var(--danger)" : "var(--success)",
          boxShadow: "0 0 0 4px rgba(0,0,0,0.14)",
        }}
      />
      {polluting ? "Polluant" : "Vert"}
    </span>
  );
}

function Pill({ active, onClick, children, title }) {
  return (
    <button
      title={title}
      onClick={onClick}
      style={{
        ...styles.pill,
        background: active ? "rgba(66,245,152,0.16)" : "rgba(255,255,255,0.05)",
        borderColor: active ? "rgba(66,245,152,0.28)" : "rgba(255,255,255,0.10)",
        color: active ? "#eafff4" : "rgba(234,234,240,0.86)",
      }}
    >
      {children}
    </button>
  );
}

function Section({ title, subtitle, actions, children, variant = "default" }) {
  const cardStyle = variant === "dashboard" ? styles.cardDash : styles.card;
  return (
    <section style={cardStyle}>
      {(title || actions) && (
        <div style={styles.sectionHeader}>
          <div>
            {title ? <h2 style={styles.h2}>{title}</h2> : null}
            {subtitle ? <p style={styles.sub}>{subtitle}</p> : null}
          </div>
          {actions ? <div style={styles.actions}>{actions}</div> : null}
        </div>
      )}
      {children}
    </section>
  );
}

function SkeletonRow() {
  return (
    <div style={styles.skelRow}>
      <div style={styles.skel} />
      <div style={styles.skel} />
      <div style={styles.skel} />
    </div>
  );
}

function EmptyState({ title, hint, action }) {
  return (
    <div style={styles.empty}>
      <div style={styles.emptyIcon}>🌱</div>
      <div style={styles.emptyTitle}>{title}</div>
      <div style={styles.emptyHint}>{hint}</div>
      {action ? <div style={{ marginTop: 12 }}>{action}</div> : null}
    </div>
  );
}

/* ===================== TOASTS ===================== */

function ToastHost({ toasts, onClose }) {
  return (
    <div style={styles.toastHost} aria-live="polite" aria-relevant="additions">
      {toasts.map((t) => (
        <div
          key={t.id}
          style={{
            ...styles.toast,
            borderColor: t.type === "success" ? "rgba(66,245,152,0.30)" : "rgba(255,107,107,0.30)",
          }}
        >
          <div style={{ fontWeight: 900 }}>{t.type === "success" ? "✅ Succès" : "❌ Erreur"}</div>
          <div style={{ opacity: 0.88, fontSize: 13 }}>{t.message}</div>
          <button style={styles.toastClose} onClick={() => onClose(t.id)} aria-label="Fermer">
            ✕
          </button>
        </div>
      ))}
    </div>
  );
}

/* ===================== MODAL CONFIRM ===================== */

function ConfirmModal({ open, title, message, dangerText = "Supprimer", cancelText = "Annuler", onCancel, onConfirm }) {
  const confirmRef = useRef(null);

  useEffect(() => {
    if (open) setTimeout(() => confirmRef.current?.focus(), 0);
  }, [open]);

  useEffect(() => {
    if (!open) return;
    const onKey = (e) => {
      if (e.key === "Escape") onCancel?.();
      if (e.key === "Enter") onConfirm?.();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, onCancel, onConfirm]);

  if (!open) return null;

  return (
    <div style={styles.modalOverlay} role="dialog" aria-modal="true">
      <div style={styles.modal}>
        <div style={{ display: "flex", justifyContent: "space-between", gap: 10 }}>
          <div>
            <div style={styles.modalTitle}>{title}</div>
            <div style={styles.modalMsg}>{message}</div>
          </div>
          <button onClick={onCancel} style={styles.modalX} aria-label="Fermer">
            ✕
          </button>
        </div>

        <div style={styles.modalActions}>
          <button onClick={onCancel} style={styles.btnGhost}>
            {cancelText}
          </button>
          <button ref={confirmRef} onClick={onConfirm} style={styles.btnDanger}>
            {dangerText}
          </button>
        </div>
      </div>
    </div>
  );
}

/* ===================== MODAL GENERATOR (QUESTIONNAIRE) ===================== */

function GenerateModal({ open, onCancel, onGenerate, busy }) {
  const [profile, setProfile] = useState("BALANCED"); // ECO | BALANCED | HIGH
  const [count, setCount] = useState(25);
  const [budget, setBudget] = useState("MEDIUM"); // LOW | MEDIUM | HIGH
  const [channels, setChannels] = useState({ ONLINE: true, CARD: true });
  const [cats, setCats] = useState({
    SHOPPING: true,
    ENERGY: true,
    TRANSPORT: true,
    GROCERIES: true,
    FOOD: true,
  });
  const [currency, setCurrency] = useState("MAD");
  const [countryCode, setCountryCode] = useState("MA");

  useEffect(() => {
    if (!open) return;
    setProfile("BALANCED");
    setCount(25);
    setBudget("MEDIUM");
    setChannels({ ONLINE: true, CARD: true });
    setCats({ SHOPPING: true, ENERGY: true, TRANSPORT: true, GROCERIES: true, FOOD: true });
    setCurrency("MAD");
    setCountryCode("MA");
  }, [open]);

  useEffect(() => {
    if (!open) return;
    const onKey = (e) => {
      if (e.key === "Escape") onCancel?.();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, onCancel]);

  if (!open) return null;

  const toggleCat = (k) => setCats((p) => ({ ...p, [k]: !p[k] }));
  const toggleCh = (k) => setChannels((p) => ({ ...p, [k]: !p[k] }));

  const selectedCats = Object.entries(cats).filter(([, v]) => v).map(([k]) => k);
  const selectedChannels = Object.entries(channels).filter(([, v]) => v).map(([k]) => k);

  const canGenerate = selectedCats.length > 0 && selectedChannels.length > 0 && count > 0 && !busy;

  return (
    <div style={styles.modalOverlay} role="dialog" aria-modal="true">
      <div style={{ ...styles.modal, width: "min(720px, 100%)" }}>
        <div style={{ display: "flex", justifyContent: "space-between", gap: 10 }}>
          <div>
            <div style={styles.modalTitle}>Générer des transactions (questionnaire)</div>
            <div style={styles.modalMsg}>Choisis un profil + budget, puis on génère des transactions réalistes.</div>
          </div>
          <button onClick={onCancel} style={styles.modalX} aria-label="Fermer">
            ✕
          </button>
        </div>

        <div style={{ marginTop: 12, display: "grid", gap: 12 }}>
          <div style={styles.genGrid}>
            <label style={styles.label}>
              PROFIL
              <select style={styles.input} value={profile} onChange={(e) => setProfile(e.target.value)}>
                <option value="ECO">Éco (plutôt vert)</option>
                <option value="BALANCED">Équilibré</option>
                <option value="HIGH">Intensif (plus polluant)</option>
              </select>
            </label>

            <label style={styles.label}>
              BUDGET
              <select style={styles.input} value={budget} onChange={(e) => setBudget(e.target.value)}>
                <option value="LOW">Faible</option>
                <option value="MEDIUM">Moyen</option>
                <option value="HIGH">Élevé</option>
              </select>
            </label>

            <label style={styles.label}>
              NOMBRE
              <input
                style={styles.input}
                type="number"
                min="1"
                max="500"
                value={count}
                onChange={(e) => setCount(clamp(e.target.value, 1, 500))}
              />
            </label>

            <label style={styles.label}>
              PAYS
              <input
                style={styles.input}
                value={countryCode}
                onChange={(e) => setCountryCode(e.target.value.toUpperCase().slice(0, 2))}
              />
            </label>

            <label style={styles.label}>
              DEVISE
              <select style={styles.input} value={currency} onChange={(e) => setCurrency(e.target.value)}>
                <option value="MAD">MAD</option>
                <option value="EUR">EUR</option>
                <option value="USD">USD</option>
              </select>
            </label>
          </div>

          <div style={{ display: "grid", gap: 10, gridTemplateColumns: "1fr 1fr" }}>
            <div style={styles.genBox}>
              <div style={styles.genBoxTitle}>Catégories incluses</div>
              <div style={styles.genPills}>
                {CATEGORIES.map((c) => (
                  <button
                    key={c}
                    onClick={() => toggleCat(c)}
                    style={{
                      ...styles.genChip,
                      background: cats[c] ? "rgba(66,245,152,0.12)" : "rgba(255,255,255,0.05)",
                      borderColor: cats[c] ? "rgba(66,245,152,0.22)" : "rgba(255,255,255,0.10)",
                      color: cats[c] ? "#eafff4" : "rgba(234,234,240,0.82)",
                    }}
                    type="button"
                  >
                    {cats[c] ? "✓ " : ""}
                    {c}
                  </button>
                ))}
              </div>
            </div>

            <div style={styles.genBox}>
              <div style={styles.genBoxTitle}>Canaux inclus</div>
              <div style={styles.genPills}>
                {CHANNELS.map((c) => (
                  <button
                    key={c}
                    onClick={() => toggleCh(c)}
                    style={{
                      ...styles.genChip,
                      background: channels[c] ? "rgba(66,245,152,0.12)" : "rgba(255,255,255,0.05)",
                      borderColor: channels[c] ? "rgba(66,245,152,0.22)" : "rgba(255,255,255,0.10)",
                      color: channels[c] ? "#eafff4" : "rgba(234,234,240,0.82)",
                    }}
                    type="button"
                  >
                    {channels[c] ? "✓ " : ""}
                    {c}
                  </button>
                ))}
              </div>
              <div style={{ marginTop: 10, fontSize: 12.5, color: "rgba(234,234,240,0.70)" }}>
                Astuce : profil <b>Intensif</b> + budget <b>Élevé</b> ⇒ souvent plus de CO₂.
              </div>
            </div>
          </div>
        </div>

        <div style={styles.modalActions}>
          <button onClick={onCancel} style={styles.btnGhost} disabled={busy}>
            Annuler
          </button>
          <button
            onClick={() =>
              onGenerate?.({
                profile,
                budget,
                count,
                currency,
                countryCode,
                categories: selectedCats,
                channels: selectedChannels,
              })
            }
            style={{
              ...styles.btnPrimary,
              opacity: canGenerate ? 1 : 0.65,
              cursor: canGenerate ? "pointer" : "not-allowed",
            }}
            disabled={!canGenerate}
          >
            {busy ? "Génération..." : "Générer"}
          </button>
        </div>
      </div>
    </div>
  );
}

/* ===================== DRAWER DETAILS ===================== */

function TxDrawer({ open, tx, onClose, onDelete }) {
  useEffect(() => {
    if (!open) return;
    const onKey = (e) => {
      if (e.key === "Escape") onClose?.();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, onClose]);

  if (!open || !tx) return null;

  return (
    <div style={styles.drawerOverlay} role="dialog" aria-modal="true">
      <div style={styles.drawer}>
        <div style={styles.drawerTop}>
          <div>
            <div style={styles.drawerTitle}>Détails transaction</div>
            <div style={styles.drawerSub}>#{tx.id}</div>
          </div>
          <button onClick={onClose} style={styles.modalX} aria-label="Fermer">
            ✕
          </button>
        </div>

        <div style={styles.drawerBody}>
          <div style={styles.kv}>
            <span style={styles.k}>Catégorie</span>
            <span style={styles.v}>{tx.merchantCategory}</span>
          </div>
          <div style={styles.kv}>
            <span style={styles.k}>Canal</span>
            <span style={styles.v}>{tx.channel}</span>
          </div>
          <div style={styles.kv}>
            <span style={styles.k}>Montant</span>
            <span style={styles.v}>
              {fmtMoney(tx.amount)} {tx.currency}
            </span>
          </div>
          <div style={styles.kv}>
            <span style={styles.k}>Empreinte</span>
            <span style={styles.v}>{fmtKg(tx.carbonKg)} kg CO₂</span>
          </div>

          <div style={{ marginTop: 10 }}>{impactBadge(tx.carbonKg)}</div>
        </div>

        <div style={styles.drawerActions}>
          <button onClick={onClose} style={styles.btnGhost}>
            Fermer
          </button>
          <button onClick={() => onDelete?.(tx.id)} style={styles.btnDanger}>
            Supprimer
          </button>
        </div>
      </div>
    </div>
  );
}

/* ===================== APP ===================== */

export default function App() {
  const [userId] = useState(1);

  const [transactions, setTransactions] = useState([]);
  const [loading, setLoading] = useState(false);
  const [err, setErr] = useState(null);

  const [form, setForm] = useState(INITIAL_FORM);
  const [creating, setCreating] = useState(false);
  const [deletingId, setDeletingId] = useState(null);

  const isNarrow = useIsNarrow();
  const [query, setQuery] = useState("");
  const debouncedQuery = useDebouncedValue(query, 220);

  const [page, setPage] = useState(1);

  const [impactFilter, setImpactFilter] = useState("ALL");
  const [categoryFilter, setCategoryFilter] = useState("ALL");
  const [channelFilter, setChannelFilter] = useState("ALL");

  const [sort, setSort] = useState({ key: "id", dir: "desc" });

  const [toasts, setToasts] = useState([]);
  const pushToast = useCallback((type, message) => {
    const id = crypto?.randomUUID?.() ?? String(Date.now() + Math.random());
    const toast = { id, type, message };
    setToasts((p) => [toast, ...p].slice(0, 4));
    setTimeout(() => setToasts((p) => p.filter((x) => x.id !== id)), 3200);
  }, []);
  const closeToast = useCallback((id) => setToasts((p) => p.filter((x) => x.id !== id)), []);

  // confirm modal: either ONE or ALL
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [pendingDelete, setPendingDelete] = useState(null); // { type: 'ONE'|'ALL', id?: number }

  // generator modal
  const [genOpen, setGenOpen] = useState(false);
  const [genBusy, setGenBusy] = useState(false);

  // drawer
  const [drawerOpen, setDrawerOpen] = useState(false);
  const [selectedTx, setSelectedTx] = useState(null);

  const searchRef = useRef(null);

  /* ---------- API ---------- */
  const load = useCallback(async (uid, signal) => {
    setLoading(true);
    setErr(null);
    try {
      const res = await fetch(`/api/transactions?userId=${uid}`, { signal });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      const data = await res.json();
      setTransactions(Array.isArray(data) ? data : []);
    } catch (e) {
      if (e?.name === "AbortError") return;
      setErr(e?.message ?? "Erreur inconnue");
      setTransactions([]);
    } finally {
      setLoading(false);
    }
  }, []);

  const onRefresh = useCallback(() => {
    const ctrl = new AbortController();
    load(userId, ctrl.signal);
    pushToast("success", "Données rafraîchies.");
  }, [userId, load, pushToast]);

  useEffect(() => {
    const ctrl = new AbortController();
    load(userId, ctrl.signal);
    return () => ctrl.abort();
  }, [userId, load]);

  /* ---------- Derived (IMPORTANT: before callbacks that use them) ---------- */
  const filtered = useMemo(() => {
    const q = debouncedQuery.trim().toLowerCase();

    return transactions.filter((t) => {
      const cat = String(t?.merchantCategory ?? "");
      const ch = String(t?.channel ?? "");
      const cur = String(t?.currency ?? "");
      const amt = String(t?.amount ?? "");
      const co2 = String(t?.carbonKg ?? "");

      const matchSearch =
        !q ||
        cat.toLowerCase().includes(q) ||
        ch.toLowerCase().includes(q) ||
        cur.toLowerCase().includes(q) ||
        amt.toLowerCase().includes(q) ||
        co2.toLowerCase().includes(q);

      if (!matchSearch) return false;
      if (categoryFilter !== "ALL" && cat !== categoryFilter) return false;
      if (channelFilter !== "ALL" && ch !== channelFilter) return false;

      const isPolluting = toNumber(t?.carbonKg) > 0.5;
      if (impactFilter === "GREEN" && isPolluting) return false;
      if (impactFilter === "POLLUTING" && !isPolluting) return false;

      return true;
    });
  }, [transactions, debouncedQuery, categoryFilter, channelFilter, impactFilter]);

  const sorted = useMemo(() => {
    const { key, dir } = sort;
    const sign = dir === "asc" ? 1 : -1;

    const get = (t) => {
      if (key === "amount") return toNumber(t?.amount);
      if (key === "carbonKg") return toNumber(t?.carbonKg);
      if (key === "merchantCategory") return String(t?.merchantCategory ?? "");
      if (key === "channel") return String(t?.channel ?? "");
      if (key === "id") return toNumber(t?.id);
      return String(t?.[key] ?? "");
    };

    const copy = [...filtered];
    copy.sort((a, b) => {
      const va = get(a);
      const vb = get(b);
      if (typeof va === "number" && typeof vb === "number") return (va - vb) * sign;
      return String(va).localeCompare(String(vb), undefined, { sensitivity: "base" }) * sign;
    });
    return copy;
  }, [filtered, sort]);

  const pageSize = PAGE_SIZE_FIXED;
  const pageCount = useMemo(() => Math.max(1, Math.ceil(sorted.length / pageSize)), [sorted.length, pageSize]);

  useEffect(() => setPage((p) => Math.min(p, pageCount)), [pageCount]);

  const paged = useMemo(() => {
    const start = (page - 1) * pageSize;
    return sorted.slice(start, start + pageSize);
  }, [sorted, page, pageSize]);

  const isEmpty = !loading && !err && transactions.length === 0;

  /* ---------- Handlers ---------- */
  const onChange = useCallback(
    (key) => (e) => {
      const isNumber = e.target.type === "number";
      const val = isNumber ? Number(e.target.value) : e.target.value;
      setForm((p) => ({ ...p, [key]: val }));
    },
    []
  );

  const createTx = useCallback(
    async (e) => {
      e.preventDefault();
      setCreating(true);
      setErr(null);

      try {
        const payload = {
          userId: Number(form.userId),
          merchantCategory: String(form.merchantCategory).trim(),
          countryCode: String(form.countryCode).trim(),
          channel: String(form.channel).trim(),
          amount: Number(form.amount),
          currency: String(form.currency).trim(),
        };

        if (!payload.merchantCategory || !payload.channel || !payload.currency) throw new Error("Champs invalides.");
        if (!(payload.amount > 0)) throw new Error("Le montant doit être > 0.");

        const res = await fetch("/api/transactions", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(payload),
        });

        if (!res.ok) {
          const text = await res.text();
          throw new Error(`Création impossible (HTTP ${res.status}) ${text}`);
        }

        const ctrl = new AbortController();
        await load(userId, ctrl.signal);

        pushToast("success", "Transaction créée.");
        setForm((p) => ({ ...p, amount: 0.01 }));
        setPage(1);
      } catch (e2) {
        setErr(e2?.message ?? "Erreur inconnue");
      } finally {
        setCreating(false);
      }
    },
    [form, userId, load, pushToast]
  );

  const toggleSort = useCallback((key) => {
    setSort((s) => {
      if (s.key !== key) return { key, dir: "asc" };
      return { key, dir: s.dir === "asc" ? "desc" : "asc" };
    });
    setPage(1);
  }, []);

  const sortIcon = useCallback(
    (key) => {
      if (sort.key !== key) return "↕";
      return sort.dir === "asc" ? "↑" : "↓";
    },
    [sort]
  );

  const exportCsv = useCallback(() => {
    const csv = toCSV(sorted);
    const stamp = new Date().toISOString().slice(0, 19).replace(/[:T]/g, "-");
    downloadTextFile(`greenbank-transactions-${stamp}.csv`, csv, "text/csv;charset=utf-8");
    pushToast("success", `Export CSV: ${sorted.length} ligne(s).`);
  }, [sorted, pushToast]);

  const openDetails = useCallback((tx) => {
    setSelectedTx(tx);
    setDrawerOpen(true);
  }, []);

  const askDeleteOne = useCallback((id) => {
    setPendingDelete({ type: "ONE", id });
    setConfirmOpen(true);
  }, []);

  const askDeleteAll = useCallback(() => {
    setPendingDelete({ type: "ALL" });
    setConfirmOpen(true);
  }, []);

  const confirmDelete = useCallback(async () => {
    const pd = pendingDelete;
    setConfirmOpen(false);
    if (!pd) return;

    setErr(null);

    try {
      // Delete ONE
      if (pd.type === "ONE") {
        const id = pd.id;
        if (id === undefined || id === null) return;

        setDeletingId(id);
        const res = await fetch(`/api/transactions/${id}`, { method: "DELETE" });
        if (!res.ok) {
          const text = await res.text();
          throw new Error(`Suppression impossible (HTTP ${res.status}) ${text}`);
        }

        const ctrl = new AbortController();
        await load(userId, ctrl.signal);

        pushToast("success", `Transaction #${id} supprimée.`);
        setDrawerOpen(false);
        setSelectedTx(null);
        return;
      }

      // Delete ALL (client-side loop)
      if (pd.type === "ALL") {
        if (transactions.length === 0) {
          pushToast("success", "Aucune transaction à supprimer.");
          return;
        }

        setDeletingId(-1); // special busy
        const ids = transactions.map((t) => t?.id).filter((x) => x !== undefined && x !== null);

        let ok = 0;
        for (const id of ids) {
          const res = await fetch(`/api/transactions/${id}`, { method: "DELETE" });
          if (res.ok) ok += 1;
        }

        const ctrl = new AbortController();
        await load(userId, ctrl.signal);

        pushToast("success", `Suppression: ${ok}/${ids.length} transaction(s).`);
        setDrawerOpen(false);
        setSelectedTx(null);
      }
    } catch (e) {
      setErr(e?.message ?? "Erreur inconnue");
      pushToast("error", e?.message ?? "Erreur inconnue");
    } finally {
      setDeletingId(null);
      setPendingDelete(null);
    }
  }, [pendingDelete, userId, load, pushToast, transactions]);

  const clearFilters = useCallback(() => {
    setQuery("");
    setImpactFilter("ALL");
    setCategoryFilter("ALL");
    setChannelFilter("ALL");
    setPage(1);
    pushToast("success", "Filtres réinitialisés.");
  }, [pushToast]);

  const openGenerator = useCallback(() => setGenOpen(true), []);

  const generateTransactions = useCallback(
    async (opts) => {
      setGenBusy(true);
      setErr(null);

      try {
        const { profile, budget, count, currency, countryCode, categories, channels } = opts;

        const budgetRanges = {
          LOW: [5, 150],
          MEDIUM: [10, 600],
          HIGH: [30, 2500],
        };

        const baseWeights = {
          ECO: { ENERGY: 1, TRANSPORT: 1, GROCERIES: 3, FOOD: 3, SHOPPING: 1 },
          BALANCED: { ENERGY: 2, TRANSPORT: 2, GROCERIES: 2, FOOD: 2, SHOPPING: 2 },
          HIGH: { ENERGY: 3, TRANSPORT: 3, GROCERIES: 2, FOOD: 2, SHOPPING: 4 },
        };

        const [minA, maxA] = budgetRanges[budget] ?? budgetRanges.MEDIUM;
        const weights = baseWeights[profile] ?? baseWeights.BALANCED;

        const buildBag = (catsList) => {
          const bag = [];
          for (const c of catsList) {
            const w = clamp(weights[c] ?? 2, 1, 6);
            for (let i = 0; i < w; i++) bag.push(c);
          }
          return bag.length ? bag : catsList;
        };

        const catBag = buildBag(categories);
        const total = clamp(count, 1, 500);

        const payloads = Array.from({ length: total }, () => {
          const merchantCategory = pick(catBag);
          const channel = pick(channels);

          let amount = randFloat(minA, maxA);
          if (merchantCategory === "ENERGY") amount *= 1.25;
          if (merchantCategory === "TRANSPORT") amount *= 0.9;
          if (merchantCategory === "GROCERIES") amount *= 0.8;
          if (merchantCategory === "FOOD") amount *= 0.7;
          if (merchantCategory === "SHOPPING") amount *= 1.35;

          amount = Math.max(0.01, Math.round(amount * 100) / 100);

          return {
            userId: 1,
            merchantCategory,
            countryCode: String(countryCode || "MA").trim(),
            channel,
            amount,
            currency: String(currency || "MAD").trim(),
          };
        });

        const postOne = async (payload) => {
          const res = await fetch("/api/transactions", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify(payload),
          });
          return res.ok;
        };

        const concurrency = 6;
        let created = 0;
        for (let i = 0; i < payloads.length; i += concurrency) {
          const slice = payloads.slice(i, i + concurrency);
          const results = await Promise.allSettled(slice.map((p) => postOne(p)));
          for (const r of results) {
            if (r.status === "fulfilled" && r.value === true) created += 1;
          }
        }

        const ctrl = new AbortController();
        await load(userId, ctrl.signal);

        pushToast("success", `Génération: ${created}/${payloads.length} transaction(s).`);
        setGenOpen(false);
        setPage(1);
      } catch (e) {
        setErr(e?.message ?? "Erreur inconnue");
        pushToast("error", e?.message ?? "Erreur inconnue");
      } finally {
        setGenBusy(false);
      }
    },
    [load, userId, pushToast]
  );

  const confirmTitle = pendingDelete?.type === "ALL" ? "Confirmer la suppression (tout)" : "Confirmer la suppression";
  const confirmMessage =
    pendingDelete?.type === "ALL"
      ? `Voulez-vous supprimer TOUTES les transactions ? (${transactions.length} transaction(s))`
      : pendingDelete?.type === "ONE"
      ? `Voulez-vous supprimer la transaction #${pendingDelete?.id} ?`
      : "";

  /* ---------- UI ---------- */
  return (
    <div style={styles.page}>
      <ToastHost toasts={toasts} onClose={closeToast} />

      <ConfirmModal
        open={confirmOpen}
        title={confirmTitle}
        message={confirmMessage}
        dangerText={pendingDelete?.type === "ALL" ? "Tout supprimer" : "Supprimer"}
        onCancel={() => {
          setConfirmOpen(false);
          setPendingDelete(null);
        }}
        onConfirm={confirmDelete}
      />

      <GenerateModal open={genOpen} onCancel={() => setGenOpen(false)} onGenerate={generateTransactions} busy={genBusy} />

      <TxDrawer open={drawerOpen} tx={selectedTx} onClose={() => setDrawerOpen(false)} onDelete={(id) => askDeleteOne(id)} />

      <div style={styles.shell}>
        <header style={styles.header}>
          <div style={styles.brand}>
            <div style={styles.logo}>🌱</div>
            <div>
              <h1 style={styles.h1}>Green Bank</h1>
              <p style={styles.sub}>Transactions & suivi CO₂</p>
            </div>
          </div>

          <div style={styles.headerRight}>
            <span style={styles.badgeOk}>Backend OK :8081</span>
            <button onClick={onRefresh} style={{ ...styles.btnGhost, opacity: loading ? 0.7 : 1 }} disabled={loading}>
              ⟳ Refresh
            </button>
          </div>
        </header>

        <div style={{ marginTop: 14 }}>
          <Section title="📊 Dashboard" subtitle={null} variant="dashboard">
            <div style={styles.dashWrap}>
              <Dashboard transactions={transactions} />
            </div>
          </Section>
        </div>

        <main style={{ ...styles.grid, gridTemplateColumns: isNarrow ? "1fr" : "1.6fr 1fr", alignItems: "start" }}>
          {/* TABLE */}
          <Section title={null} subtitle={null} actions={null}>
            <div style={styles.txHeader}>
              <div style={styles.txTitle}>Transactions</div>

              <div style={styles.txMidRow}>
                <div style={styles.pillsRowLeft}>
                  <Pill
                    active={impactFilter === "ALL"}
                    onClick={() => {
                      setImpactFilter("ALL");
                      setPage(1);
                    }}
                  >
                    Tous
                  </Pill>
                  <Pill
                    active={impactFilter === "GREEN"}
                    onClick={() => {
                      setImpactFilter("GREEN");
                      setPage(1);
                    }}
                  >
                    Vert
                  </Pill>
                  <Pill
                    active={impactFilter === "POLLUTING"}
                    onClick={() => {
                      setImpactFilter("POLLUTING");
                      setPage(1);
                    }}
                  >
                    Polluant
                  </Pill>
                </div>

                <div style={styles.resultBadge}>
                  Résultats: <b>{sorted.length}</b>
                </div>
              </div>

              <div style={styles.controlsRow}>
                <input
                  ref={searchRef}
                  value={query}
                  onChange={(e) => {
                    setQuery(e.target.value);
                    setPage(1);
                  }}
                  style={{ ...styles.search, width: 260 }}
                  placeholder="Rechercher…"
                />

                <select
                  style={styles.selectSmall}
                  value={categoryFilter}
                  onChange={(e) => {
                    setCategoryFilter(e.target.value);
                    setPage(1);
                  }}
                  title="Filtrer par catégorie"
                >
                  <option value="ALL">Catégorie: Toutes</option>
                  {CATEGORIES.map((c) => (
                    <option key={c} value={c}>
                      {c}
                    </option>
                  ))}
                </select>

                <select
                  style={styles.selectSmall}
                  value={channelFilter}
                  onChange={(e) => {
                    setChannelFilter(e.target.value);
                    setPage(1);
                  }}
                  title="Filtrer par canal"
                >
                  <option value="ALL">Canal: Tous</option>
                  {CHANNELS.map((c) => (
                    <option key={c} value={c}>
                      {c}
                    </option>
                  ))}
                </select>

                <button onClick={exportCsv} style={styles.btnGhost} title="Exporter en CSV">
                  ⭳ CSV
                </button>

                <button onClick={openGenerator} style={styles.btnGhost} title="Générer des transactions via questionnaire">
                  🧪 Générer
                </button>

                <button
                  onClick={askDeleteAll}
                  style={{
                    ...styles.btnDanger,
                    opacity: deletingId === -1 ? 0.65 : 1,
                    cursor: deletingId === -1 ? "not-allowed" : "pointer",
                  }}
                  disabled={deletingId === -1 || transactions.length === 0}
                  title={transactions.length === 0 ? "Aucune transaction" : "Supprimer toutes les transactions"}
                >
                  {deletingId === -1 ? "Suppression..." : "🧹 Tout supprimer"}
                </button>

                <button onClick={clearFilters} style={styles.btnGhost} title="Réinitialiser">
                  ✕ Clear
                </button>
              </div>
            </div>

            {err ? (
              <div style={styles.alertErr}>
                ❌ {err}{" "}
                <button onClick={onRefresh} style={{ ...styles.btnGhost, marginLeft: 10 }}>
                  Réessayer
                </button>
              </div>
            ) : null}

            {loading ? (
              <div style={{ display: "grid", gap: 10 }}>
                <SkeletonRow />
                <SkeletonRow />
                <SkeletonRow />
              </div>
            ) : null}

            {!loading && !err && isEmpty ? (
              <EmptyState
                title="Aucune transaction"
                hint="Crée une première transaction à droite ou utilise “Générer”."
                action={
                  <button onClick={openGenerator} style={styles.btnPrimary}>
                    🧪 Générer des transactions
                  </button>
                }
              />
            ) : null}

            {!loading && !err && sorted.length > 0 ? (
              <>
                <div style={styles.tableWrap}>
                  <table style={styles.table}>
                    <thead>
                      <tr>
                        <th style={styles.th}>
                          <button style={styles.thBtn} onClick={() => toggleSort("id")}>
                            # <span style={styles.sort}>{sortIcon("id")}</span>
                          </button>
                        </th>
                        <th style={styles.th}>
                          <button style={styles.thBtn} onClick={() => toggleSort("merchantCategory")}>
                            Catégorie <span style={styles.sort}>{sortIcon("merchantCategory")}</span>
                          </button>
                        </th>
                        <th style={styles.th}>
                          <button style={styles.thBtn} onClick={() => toggleSort("channel")}>
                            Canal <span style={styles.sort}>{sortIcon("channel")}</span>
                          </button>
                        </th>

                        <th style={{ ...styles.th, textAlign: "right" }}>
                          <button style={{ ...styles.thBtn, justifyContent: "flex-end" }} onClick={() => toggleSort("amount")}>
                            Montant <span style={styles.sort}>{sortIcon("amount")}</span>
                          </button>
                        </th>

                        <th style={{ ...styles.th, textAlign: "right" }}>
                          <button style={{ ...styles.thBtn, justifyContent: "flex-end" }} onClick={() => toggleSort("carbonKg")}>
                            CO₂ (kg) <span style={styles.sort}>{sortIcon("carbonKg")}</span>
                          </button>
                        </th>

                        <th style={{ ...styles.th, textAlign: "center" }}>
                          <button style={{ ...styles.thBtn, justifyContent: "center" }} disabled>
                            Impact
                          </button>
                        </th>

                        <th style={{ ...styles.th, textAlign: "center" }}>
                          <button style={{ ...styles.thBtn, justifyContent: "center" }} disabled>
                            Actions
                          </button>
                        </th>
                      </tr>
                    </thead>

                    <tbody>
                      {paged.map((t, idx) => (
                        <tr key={t.id} style={{ ...styles.tr, background: idx % 2 ? "rgba(255,255,255,0.02)" : "transparent" }}>
                          <td style={{ ...styles.tdMono, cursor: "pointer" }} onClick={() => openDetails(t)} title="Voir détails">
                            {t.id}
                          </td>
                          <td style={{ ...styles.tdMono, cursor: "pointer" }} onClick={() => openDetails(t)} title="Voir détails">
                            {t.merchantCategory}
                          </td>
                          <td style={{ ...styles.tdMono, cursor: "pointer" }} onClick={() => openDetails(t)} title="Voir détails">
                            {t.channel}
                          </td>

                          <td style={{ ...styles.td, textAlign: "right", cursor: "pointer" }} onClick={() => openDetails(t)} title="Voir détails">
                            <span style={styles.money}>
                              {fmtMoney(t.amount)} <span style={styles.moneyCur}>{t.currency}</span>
                            </span>
                          </td>

                          <td style={{ ...styles.td, textAlign: "right", cursor: "pointer" }} onClick={() => openDetails(t)} title="Voir détails">
                            {fmtKg(t.carbonKg)}
                          </td>

                          <td style={{ ...styles.td, textAlign: "center" }}>{impactBadge(t.carbonKg)}</td>

                          <td style={{ ...styles.td, textAlign: "center" }}>
                            <button
                              style={{
                                ...styles.btnDanger,
                                opacity: deletingId === t.id ? 0.65 : 1,
                                cursor: deletingId === t.id ? "not-allowed" : "pointer",
                              }}
                              disabled={deletingId === t.id || deletingId === -1}
                              onClick={() => askDeleteOne(t.id)}
                            >
                              {deletingId === t.id ? "Suppression..." : "Supprimer"}
                            </button>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>

                <div style={styles.pager}>
                  <div style={styles.pagerText}>
                    {sorted.length} résultat(s) • {PAGE_SIZE_FIXED}/page • page {page}/{pageCount}
                  </div>
                  <div style={styles.pagerRight}>
                    <button style={styles.btnGhost} onClick={() => setPage(1)} disabled={page === 1}>
                      ⟪
                    </button>
                    <button style={styles.btnGhost} onClick={() => setPage((p) => Math.max(1, p - 1))} disabled={page === 1}>
                      ←
                    </button>
                    <button style={styles.btnGhost} onClick={() => setPage((p) => Math.min(pageCount, p + 1))} disabled={page === pageCount}>
                      →
                    </button>
                    <button style={styles.btnGhost} onClick={() => setPage(pageCount)} disabled={page === pageCount}>
                      ⟫
                    </button>
                  </div>
                </div>
              </>
            ) : null}
          </Section>

          {/* FORM */}
          <Section title={null} subtitle={null}>
            <div style={styles.txHeader}>
              <div style={styles.txTitle}>Nouvelle transaction</div>
              <div style={styles.txMidRow} />
              <div style={styles.controlsRow} />
            </div>

            <form onSubmit={createTx} style={styles.formCompact}>
              <label style={styles.label}>
                CATEGORIE
                <select style={styles.input} value={form.merchantCategory} onChange={onChange("merchantCategory")}>
                  {CATEGORIES.map((c) => (
                    <option key={c} value={c}>
                      {c}
                    </option>
                  ))}
                </select>
              </label>

              <label style={styles.label}>
                CANAL
                <select style={styles.input} value={form.channel} onChange={onChange("channel")}>
                  {CHANNELS.map((c) => (
                    <option key={c} value={c}>
                      {c}
                    </option>
                  ))}
                </select>
              </label>

              <label style={styles.label}>
                MONTANT
                <input style={styles.input} type="number" step="0.01" min="0.01" value={form.amount} onChange={onChange("amount")} />
              </label>

              <label style={styles.label}>
                DEVISE
                <select style={styles.input} value={form.currency} onChange={onChange("currency")}>
                  <option value="MAD">MAD</option>
                  <option value="EUR">EUR</option>
                  <option value="USD">USD</option>
                </select>
              </label>

              <button disabled={creating} style={{ ...styles.btnPrimary, opacity: creating ? 0.75 : 1 }}>
                {creating ? "Création..." : "Créer"}
              </button>
            </form>
          </Section>
        </main>

        <footer style={styles.footer}>© Green Bank</footer>
      </div>
    </div>
  );
}

/* ===================== STYLES ===================== */

const styles = {
  page: {
    minHeight: "100vh",
    background:
      "radial-gradient(1100px 750px at 10% 0%, rgba(31,111,67,0.20), transparent 60%), radial-gradient(900px 600px at 90% 10%, rgba(66,245,152,0.08), transparent 60%), #0b0d12",
    color: "#EAEAF0",
    fontFamily: "ui-sans-serif, system-ui, -apple-system, Segoe UI, Roboto, Arial",
  },
  shell: {
    maxWidth: 1240,
    margin: "0 auto",
    padding: "20px 16px 32px",
    ["--panel"]: "rgba(20, 24, 34, 0.78)",
    ["--border"]: "rgba(255,255,255,0.08)",
    ["--muted"]: "rgba(234,234,240,0.70)",
    ["--success"]: "#42f598",
    ["--danger"]: "#ff6b6b",
  },

  header: {
    position: "sticky",
    top: 0,
    zIndex: 5,
    backdropFilter: "blur(10px)",
    background: "rgba(11,13,18,0.55)",
    border: "1px solid rgba(255,255,255,0.06)",
    borderRadius: 16,
    padding: "14px 14px",
    display: "flex",
    alignItems: "center",
    justifyContent: "space-between",
    gap: 12,
    marginBottom: 14,
  },
  brand: { display: "flex", alignItems: "center", gap: 12 },
  logo: {
    width: 44,
    height: 44,
    borderRadius: 14,
    display: "grid",
    placeItems: "center",
    background: "rgba(31,111,67,0.20)",
    border: "1px solid rgba(66,245,152,0.18)",
    boxShadow: "0 12px 30px rgba(0,0,0,0.25)",
    fontSize: 20,
  },
  h1: { margin: 0, fontSize: 22, letterSpacing: 0.2 },
  h2: { margin: 0, fontSize: 16, fontWeight: 1000, letterSpacing: 0.2 },
  sub: { margin: "4px 0 0", fontSize: 12.5, color: "var(--muted)" },

  headerRight: { display: "flex", alignItems: "center", gap: 10 },
  badgeOk: {
    padding: "7px 12px",
    borderRadius: 999,
    background: "rgba(31,111,67,0.25)",
    border: "1px solid rgba(66,245,152,0.22)",
    color: "#c8ffe4",
    whiteSpace: "nowrap",
    fontWeight: 800,
    fontSize: 13,
  },

  grid: { display: "grid", gap: 14, marginTop: 12 },

  card: {
    background: "var(--panel)",
    border: "1px solid var(--border)",
    borderRadius: 18,
    padding: 14,
    boxShadow: "0 14px 40px rgba(0,0,0,0.22)",
  },
  cardDash: {
    background: "var(--panel)",
    border: "1px solid var(--border)",
    borderRadius: 18,
    padding: 10,
    boxShadow: "0 14px 40px rgba(0,0,0,0.22)",
    overflow: "hidden",
  },
  dashWrap: { display: "block", width: "100%" },

  sectionHeader: {
    display: "flex",
    alignItems: "flex-start",
    justifyContent: "space-between",
    gap: 10,
    marginBottom: 12,
  },

  txHeader: { marginBottom: 12, display: "grid", gap: 10 },
  txTitle: { textAlign: "center", fontSize: 18, fontWeight: 1000, letterSpacing: 0.3 },

  txMidRow: { display: "flex", alignItems: "center", justifyContent: "space-between", gap: 10, flexWrap: "wrap" },
  pillsRowLeft: { display: "flex", gap: 10, alignItems: "center", flexWrap: "wrap" },

  controlsRow: {
    width: "100%",
    display: "flex",
    gap: 10,
    alignItems: "center",
    justifyContent: "center",
    flexWrap: "wrap",
  },

  resultBadge: {
    padding: "8px 10px",
    borderRadius: 999,
    border: "1px solid rgba(255,255,255,0.10)",
    background: "rgba(255,255,255,0.04)",
    color: "rgba(234,234,240,0.78)",
    fontSize: 12.5,
    fontWeight: 900,
    whiteSpace: "nowrap",
  },

  alertErr: {
    padding: "10px 12px",
    borderRadius: 12,
    background: "rgba(255,107,107,0.12)",
    border: "1px solid rgba(255,107,107,0.25)",
    color: "#ffd2d2",
    marginBottom: 10,
    fontWeight: 800,
  },

  formCompact: { display: "grid", gap: 10, alignContent: "start" },
  label: { display: "grid", gap: 6, fontSize: 12.5, color: "rgba(234,234,240,0.85)" },
  input: {
    width: "100%",
    padding: "10px 12px",
    borderRadius: 12,
    border: "1px solid rgba(255,255,255,0.10)",
    background: "rgba(11,13,18,0.55)",
    color: "#EAEAF0",
    outline: "none",
  },

  btnPrimary: {
    padding: "11px 12px",
    borderRadius: 12,
    background: "linear-gradient(180deg, rgba(66,245,152,0.24), rgba(31,111,67,0.55))",
    border: "1px solid rgba(66,245,152,0.25)",
    color: "#eafff4",
    fontWeight: 900,
    cursor: "pointer",
  },
  btnGhost: {
    padding: "9px 12px",
    borderRadius: 12,
    background: "rgba(255,255,255,0.05)",
    border: "1px solid rgba(255,255,255,0.10)",
    color: "#EAEAF0",
    fontWeight: 800,
    cursor: "pointer",
  },
  btnDanger: {
    padding: "8px 10px",
    borderRadius: 12,
    border: "1px solid rgba(255,107,107,0.28)",
    background: "rgba(255,107,107,0.10)",
    color: "#ffd2d2",
    fontWeight: 900,
    cursor: "pointer",
  },

  search: {
    width: 240,
    padding: "9px 12px",
    borderRadius: 12,
    border: "1px solid rgba(255,255,255,0.10)",
    background: "rgba(11,13,18,0.55)",
    color: "#EAEAF0",
    outline: "none",
  },
  selectSmall: {
    padding: "9px 10px",
    borderRadius: 12,
    border: "1px solid rgba(255,255,255,0.10)",
    background: "rgba(11,13,18,0.55)",
    color: "#EAEAF0",
    outline: "none",
  },

  pill: {
    padding: "8px 10px",
    borderRadius: 999,
    border: "1px solid rgba(255,255,255,0.10)",
    background: "rgba(255,255,255,0.05)",
    fontWeight: 900,
    cursor: "pointer",
  },

  tableWrap: { borderRadius: 14, border: "1px solid rgba(255,255,255,0.08)", overflowX: "auto", overflowY: "hidden" },
  table: { width: "100%", borderCollapse: "separate", borderSpacing: 0, minWidth: 720 },

  th: {
    position: "sticky",
    top: 0,
    zIndex: 2,
    background: "rgba(11,13,18,0.86)",
    backdropFilter: "blur(8px)",
    borderBottom: "1px solid rgba(255,255,255,0.10)",
    padding: 0,
    whiteSpace: "nowrap",
  },
  thBtn: {
    width: "100%",
    padding: "10px 12px",
    display: "flex",
    alignItems: "center",
    justifyContent: "space-between",
    gap: 10,
    background: "transparent",
    border: "none",
    color: "rgba(234,234,240,0.78)",
    fontWeight: 900,
    cursor: "pointer",
    textAlign: "left",
  },
  sort: { opacity: 0.7, fontWeight: 900 },

  tr: { transition: "background 140ms ease" },
  td: { padding: "10px 12px", borderBottom: "1px solid rgba(255,255,255,0.06)", verticalAlign: "middle" },
  tdMono: {
    padding: "10px 12px",
    borderBottom: "1px solid rgba(255,255,255,0.06)",
    fontFamily: "ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace",
    fontSize: 13,
  },

  money: { fontWeight: 900, letterSpacing: 0.2 },
  moneyCur: { marginLeft: 6, opacity: 0.75, fontWeight: 900 },

  pager: { marginTop: 10, display: "flex", alignItems: "center", justifyContent: "space-between", gap: 10 },
  pagerRight: { display: "flex", alignItems: "center", gap: 8 },
  pagerText: { fontSize: 12.5, color: "rgba(234,234,240,0.70)" },

  footer: {
    marginTop: 18,
    paddingTop: 10,
    borderTop: "1px solid rgba(255,255,255,0.06)",
    fontSize: 12.5,
    color: "rgba(234,234,240,0.65)",
  },

  skelRow: { display: "grid", gap: 10 },
  skel: {
    height: 12,
    borderRadius: 999,
    background: "linear-gradient(90deg, rgba(255,255,255,0.06), rgba(255,255,255,0.12), rgba(255,255,255,0.06))",
    backgroundSize: "200% 100%",
    animation: "sk 1.2s infinite",
  },

  empty: { border: "1px dashed rgba(255,255,255,0.14)", borderRadius: 16, padding: 18, textAlign: "center", background: "rgba(255,255,255,0.03)" },
  emptyIcon: { fontSize: 28 },
  emptyTitle: { marginTop: 8, fontSize: 16, fontWeight: 900 },
  emptyHint: { marginTop: 6, fontSize: 12.5, color: "rgba(234,234,240,0.70)" },

  toastHost: { position: "fixed", top: 14, right: 14, display: "grid", gap: 10, zIndex: 999, width: 320 },
  toast: { position: "relative", background: "rgba(20, 24, 34, 0.92)", border: "1px solid rgba(255,255,255,0.10)", borderRadius: 14, padding: "10px 12px", boxShadow: "0 18px 60px rgba(0,0,0,0.40)" },
  toastClose: { position: "absolute", top: 8, right: 8, width: 28, height: 28, borderRadius: 10, border: "1px solid rgba(255,255,255,0.10)", background: "rgba(255,255,255,0.05)", color: "#EAEAF0", cursor: "pointer", fontWeight: 900 },

  modalOverlay: { position: "fixed", inset: 0, background: "rgba(0,0,0,0.55)", display: "grid", placeItems: "center", zIndex: 998, padding: 16 },
  modal: { width: "min(520px, 100%)", borderRadius: 18, background: "rgba(20, 24, 34, 0.96)", border: "1px solid rgba(255,255,255,0.10)", boxShadow: "0 24px 80px rgba(0,0,0,0.55)", padding: 14 },
  modalTitle: { fontSize: 16, fontWeight: 1000 },
  modalMsg: { marginTop: 6, color: "rgba(234,234,240,0.75)", fontSize: 13 },
  modalActions: { marginTop: 12, display: "flex", justifyContent: "flex-end", gap: 10 },
  modalX: { width: 34, height: 34, borderRadius: 12, border: "1px solid rgba(255,255,255,0.10)", background: "rgba(255,255,255,0.05)", color: "#EAEAF0", cursor: "pointer", fontWeight: 900 },

  drawerOverlay: { position: "fixed", inset: 0, background: "rgba(0,0,0,0.55)", display: "grid", placeItems: "center", zIndex: 997, padding: 16 },
  drawer: { width: "min(560px, 100%)", borderRadius: 18, background: "rgba(20, 24, 34, 0.98)", border: "1px solid rgba(255,255,255,0.10)", boxShadow: "0 24px 80px rgba(0,0,0,0.55)", padding: 14 },
  drawerTop: { display: "flex", justifyContent: "space-between", gap: 10, alignItems: "flex-start" },
  drawerTitle: { fontSize: 16.5, fontWeight: 1000 },
  drawerSub: { marginTop: 4, fontSize: 12.5, color: "rgba(234,234,240,0.70)" },
  drawerBody: { marginTop: 12, display: "grid", gap: 8 },
  kv: { display: "flex", justifyContent: "space-between", gap: 10, padding: "10px 12px", borderRadius: 14, border: "1px solid rgba(255,255,255,0.08)", background: "rgba(255,255,255,0.03)" },
  k: { color: "rgba(234,234,240,0.70)", fontWeight: 800 },
  v: { fontWeight: 900 },
  drawerActions: { marginTop: 12, display: "flex", justifyContent: "flex-end", gap: 10 },

  genGrid: { display: "grid", gap: 10, gridTemplateColumns: "repeat(auto-fit, minmax(220px, 1fr))" },
  genBox: { borderRadius: 16, border: "1px solid rgba(255,255,255,0.10)", background: "rgba(255,255,255,0.03)", padding: 12 },
  genBoxTitle: { fontWeight: 900, marginBottom: 10, fontSize: 13.5, color: "rgba(234,234,240,0.85)" },
  genPills: { display: "flex", flexWrap: "wrap", gap: 8 },
  genChip: { padding: "8px 10px", borderRadius: 999, border: "1px solid rgba(255,255,255,0.10)", background: "rgba(255,255,255,0.05)", fontWeight: 900, cursor: "pointer", fontSize: 12.5 },
};

/* ===================== GLOBAL CSS PATCHES ===================== */
if (typeof document !== "undefined" && !document.getElementById("__gb_global__")) {
  const style = document.createElement("style");
  style.id = "__gb_global__";
  style.textContent = `
    @keyframes sk { 0%{background-position:0% 0} 100%{background-position:200% 0} }
    tbody tr:hover { background: rgba(66,245,152,0.04) !important; }
  `;
  document.head.appendChild(style);
}
