// src/components/Dashboard.jsx
import {
  Chart as ChartJS,
  CategoryScale,
  LinearScale,
  PointElement,
  LineElement,
  BarElement,
  ArcElement,
  Tooltip,
  Legend,
} from "chart.js";
import { Bar, Doughnut, Line } from "react-chartjs-2";
import { groupCo2ByMonth, groupSumBy, sumBy, toNumber } from "../utils/analytics";

ChartJS.register(
  CategoryScale,
  LinearScale,
  PointElement,
  LineElement,
  BarElement,
  ArcElement,
  Tooltip,
  Legend
);

/* ===================== KPI CARD ===================== */

function Card({ title, value, sub }) {
  return (
    <div
      style={{
        background: "#111827",
        border: "1px solid #2a3140",
        borderRadius: 16,
        padding: 14,
      }}
    >
      <div style={{ fontSize: 12.5, opacity: 0.8, fontWeight: 700 }}>{title}</div>
      <div style={{ fontSize: 22, fontWeight: 800, marginTop: 6 }}>{value}</div>
      {sub && <div style={{ fontSize: 12, opacity: 0.65, marginTop: 4 }}>{sub}</div>}
    </div>
  );
}

/* ===================== CHART CARD ===================== */

function ChartCard({ title, children }) {
  return (
    <div
      style={{
        background: "#161a22",
        border: "1px solid #2a3140",
        borderRadius: 16,
        padding: 16,
        display: "grid",
        gridTemplateRows: "auto 1fr",
        gap: 10,
      }}
    >
      <div
        style={{
          textAlign: "center",
          fontWeight: 800,
          fontSize: 14.5,
        }}
      >
        {title}
      </div>

      <div
        style={{
          display: "flex",
          alignItems: "center",
          justifyContent: "center",
        }}
      >
        {children}
      </div>
    </div>
  );
}

/* ===================== DASHBOARD ===================== */

export default function Dashboard({ transactions = [] }) {
  const totalCo2 = sumBy(transactions, "carbonKg");
  const totalAmount = sumBy(transactions, "amount");
  const count = transactions.length;
  const avgCo2 = count ? totalCo2 / count : 0;

  const byCategory = groupSumBy(transactions, "merchantCategory", "carbonKg").slice(0, 8);
  const byChannel = groupSumBy(transactions, "channel", "carbonKg");
  const byMonth = groupCo2ByMonth(transactions);

  const colors = [
    "rgba(82,206,138,0.85)",
    "rgba(59,130,246,0.85)",
    "rgba(245,158,11,0.85)",
    "rgba(239,68,68,0.85)",
    "rgba(168,85,247,0.85)",
    "rgba(14,165,233,0.85)",
    "rgba(234,179,8,0.85)",
    "rgba(236,72,153,0.85)",
  ];

  const barData = {
    labels: byCategory.map((x) => x.label),
    datasets: [
      {
        data: byCategory.map((x) => toNumber(x.value)),
        backgroundColor: colors,
        borderRadius: 6,
        barThickness: 26,
      },
    ],
  };

  const doughnutData = {
    labels: byChannel.map((x) => x.label),
    datasets: [
      {
        data: byChannel.map((x) => toNumber(x.value)),
        backgroundColor: colors,
        borderWidth: 2,
      },
    ],
  };

  const lineData = {
    labels: byMonth.map((x) => x.label),
    datasets: [
      {
        data: byMonth.map((x) => toNumber(x.value)),
        borderColor: "rgba(82,206,138,1)",
        backgroundColor: "rgba(82,206,138,0.18)",
        fill: true,
        tension: 0.35,
        pointRadius: 3,
      },
    ],
  };

  const optionsCommon = {
    responsive: true,
    maintainAspectRatio: false,
    plugins: {
      legend: { labels: { color: "#e7e7e7" } },
    },
    scales: {
      x: { ticks: { color: "#cbd5e1" }, grid: { color: "rgba(148,163,184,0.12)" } },
      y: { ticks: { color: "#cbd5e1" }, grid: { color: "rgba(148,163,184,0.12)" } },
    },
  };

  return (
    <div style={{ display: "grid", gap: 18 }}>
      {/* KPI */}
      <div
        style={{
          display: "grid",
          gap: 14,
          gridTemplateColumns: "repeat(auto-fit, minmax(200px, 1fr))",
        }}
      >
        <Card title="Total CO₂" value={`${totalCo2.toFixed(3)} kg`} sub="Somme des émissions" />
        <Card title="Transactions" value={count} sub="Nombre total" />
        <Card title="CO₂ moyen" value={`${avgCo2.toFixed(3)} kg/tx`} sub="Moyenne / transaction" />
        <Card title="Montant total" value={`${totalAmount.toFixed(2)} MAD`} sub="Somme des montants" />
      </div>

      {/* Bar + Doughnut */}
      <div
        style={{
          display: "grid",
          gap: 18,
          gridTemplateColumns: "repeat(auto-fit, minmax(340px, 1fr))",
          alignItems: "stretch",
        }}
      >
        <ChartCard title="CO₂ par catégorie">
          <div style={{ width: "100%", height: 240 }}>
            <Bar data={barData} options={optionsCommon} />
          </div>
        </ChartCard>

        <ChartCard title="Répartition CO₂ par canal">
          <div style={{ width: 220, height: 220 }}>
            <Doughnut data={doughnutData} />
          </div>
        </ChartCard>
      </div>

     
    </div>
  );
}
