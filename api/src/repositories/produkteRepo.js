import pool from "../config/db.js";

export async function findAll({ search = "", limit = 50, offset = 0 }) {
  const params = [];
  let sql = "SELECT * FROM produktet WHERE 1=1";
  if (search) {
    sql += " AND emri LIKE ?";
    params.push(`%${search}%`);
  }
  sql += " ORDER BY produkt_id DESC LIMIT ? OFFSET ?";
  params.push(Number(limit) || 50, Number(offset) || 0);
  const [rows] = await pool.execute(sql, params);
  return rows;
}

export async function findById(id) {
  const [rows] = await pool.execute(
    "SELECT * FROM produktet WHERE produkt_id = ?",
    [id]
  );
  return rows[0] || null;
}

export async function create({ emri, cmimi, stoku, kategoria_id = null }) {
  const [res] = await pool.execute(
    "INSERT INTO produktet (emri, cmimi, stoku, kategoria_id) VALUES (?, ?, ?, ?)",
    [emri, cmimi, stoku, kategoria_id]
  );
  return findById(res.insertId);
}

export async function update(id, { emri, cmimi, stoku, kategoria_id = null }) {
  const [res] = await pool.execute(
    "UPDATE produktet SET emri = ?, cmimi = ?, stoku = ?, kategoria_id = ? WHERE produkt_id = ?",
    [emri, cmimi, stoku, kategoria_id, id]
  );
  if (res.affectedRows === 0) return null;
  return findById(id);
}

export async function remove(id) {
  const [res] = await pool.execute("DELETE FROM produktet WHERE produkt_id = ?", [id]);
  return res.affectedRows > 0;
}
