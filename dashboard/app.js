const API = "http://localhost:4000/api";
const charts = {};

function renderChart(id, type, labels, data, label) {
  if (charts[id]) charts[id].destroy();
  charts[id] = new Chart(document.getElementById(id), {
    type,
    data: { labels, datasets: [{ label, data }] },
    options: { responsive: true }
  });
}

async function loadDashboard() {
  const qs = new URLSearchParams();
  const dataNga = document.getElementById("dataNga").value;
  const dataDeri = document.getElementById("dataDeri").value;
  const degaId = document.getElementById("degaId").value;
  if (dataNga) qs.set("dataNga", dataNga);
  if (dataDeri) qs.set("dataDeri", dataDeri);
  if (degaId) qs.set("degaId", degaId);

  const [kpiRes, chartRes] = await Promise.all([
    fetch(`${API}/analitika/kpi?${qs}`),
    fetch(`${API}/analitika/grafiket?${qs}`)
  ]);
  const kpi = await kpiRes.json();
  const ch = await chartRes.json();

  document.getElementById("kpiShitje").textContent = kpi.nr_shitjesh ?? 0;
  document.getElementById("kpiTeArdhura").textContent = `${Number(kpi.te_ardhura || 0).toFixed(2)} €`;
  document.getElementById("kpiMesatare").textContent = `${Number(kpi.mesatarja_shportes || 0).toFixed(2)} €`;
  document.getElementById("kpiKliente").textContent = kpi.kliente_aktive ?? 0;

  renderChart("chartDay", "line", ch.byDay.map(x => x.dita), ch.byDay.map(x => Number(x.totali)), "Shitjet ditore");
  renderChart("chartBranch", "bar", ch.byBranch.map(x => x.dega), ch.byBranch.map(x => Number(x.totali)), "Te ardhura sipas deges");
  renderChart("chartProducts", "bar", ch.topProducts.map(x => x.produkti), ch.topProducts.map(x => Number(x.sasia)), "Top produkte (sasia)");
  renderChart("chartCategory", "doughnut", ch.byCategory.map(x => x.kategoria), ch.byCategory.map(x => Number(x.vlera)), "Vlera sipas kategorise");
}

document.getElementById("btnFiltro").addEventListener("click", loadDashboard);
loadDashboard();
