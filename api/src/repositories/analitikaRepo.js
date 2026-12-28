import pool from "../config/db.js";

function buildFilters({ dataNga, dataDeri, degaId }) {
  const where = [];
  const params = [];
  if (dataNga) { where.push("s.data_shitjes >= ?"); params.push(dataNga); }
  if (dataDeri) { where.push("s.data_shitjes <= ?"); params.push(`${dataDeri} 23:59:59`); }
  if (degaId) { where.push("s.dege_id = ?"); params.push(Number(degaId)); }
  return { clause: where.length ? `WHERE ${where.join(" AND ")}` : "", params };
}

export async function getKpis(filters) {
  const { clause, params } = buildFilters(filters);
  const [rows] = await pool.execute(
    `SELECT
       COUNT(DISTINCT s.shitje_id) AS nr_shitjesh,
       COALESCE(SUM(a.sasia * a.cmimi_njesi), 0) AS te_ardhura,
       COALESCE(AVG(shuma_shitjes.totali), 0) AS mesatarja_shportes,
       COUNT(DISTINCT s.klient_id) AS kliente_aktive
     FROM shitjet s
     LEFT JOIN artikujt_shitjes a ON a.shitje_id = s.shitje_id
     LEFT JOIN (
       SELECT shitje_id, SUM(sasia * cmimi_njesi) AS totali
       FROM artikujt_shitjes
       GROUP BY shitje_id
     ) shuma_shitjes ON shuma_shitjes.shitje_id = s.shitje_id
     ${clause}`,
    params
  );
  return rows[0];
}

export async function getCharts(filters) {
  const { clause, params } = buildFilters(filters);

  const [byDay] = await pool.execute(
    `SELECT DATE(s.data_shitjes) AS dita, COALESCE(SUM(a.sasia * a.cmimi_njesi), 0) AS totali
     FROM shitjet s
     LEFT JOIN artikujt_shitjes a ON a.shitje_id = s.shitje_id
     ${clause}
     GROUP BY DATE(s.data_shitjes) ORDER BY dita ASC LIMIT 30`,
    params
  );

  const [byBranch] = await pool.execute(
    `SELECT COALESCE(d.emri, CONCAT('Dega ', s.dege_id)) AS dega, COALESCE(SUM(a.sasia * a.cmimi_njesi), 0) AS totali
     FROM shitjet s
     LEFT JOIN deget d ON d.dege_id = s.dege_id
     LEFT JOIN artikujt_shitjes a ON a.shitje_id = s.shitje_id
     ${clause} GROUP BY s.dege_id, d.emri ORDER BY totali DESC`,
    params
  );

  const [topProducts] = await pool.execute(
    `SELECT p.emri AS produkti, COALESCE(SUM(a.sasia), 0) AS sasia
     FROM artikujt_shitjes a
     JOIN shitjet s ON s.shitje_id = a.shitje_id
     JOIN produktet p ON p.produkt_id = a.produkt_id
     ${clause} GROUP BY p.produkt_id, p.emri ORDER BY sasia DESC LIMIT 8`,
    params
  );

  const [byCategory] = await pool.execute(
    `SELECT COALESCE(k.emri, 'Pa kategori') AS kategoria, COALESCE(SUM(a.sasia * a.cmimi_njesi), 0) AS vlera
     FROM artikujt_shitjes a
     JOIN shitjet s ON s.shitje_id = a.shitje_id
     JOIN produktet p ON p.produkt_id = a.produkt_id
     LEFT JOIN kategorite k ON k.kategori_id = p.kategori_id
     ${clause} GROUP BY k.kategori_id, k.emri ORDER BY vlera DESC`,
    params
  );

  return { byDay, byBranch, topProducts, byCategory };
}
