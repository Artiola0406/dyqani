import pool from "../config/db.js";

export async function findAll({ search = "", limit = 50, offset = 0 }) {
  const params = [];
  let sql = "SELECT klient_id, emri, mbiemri, email, telefoni, qyteti, data_regjistrimit FROM klientet WHERE 1=1";
  if (search) {
    sql += " AND (emri LIKE ? OR mbiemri LIKE ? OR email LIKE ?)";
    params.push(`%${search}%`, `%${search}%`, `%${search}%`);
  }
  sql += " ORDER BY klient_id DESC LIMIT ? OFFSET ?";
  params.push(Number(limit) || 50, Number(offset) || 0);
  const [rows] = await pool.execute(sql, params);
  return rows;
}

export async function findById(id) {
  const [rows] = await pool.execute(
    "SELECT klient_id, emri, mbiemri, email, telefoni, qyteti, data_regjistrimit FROM klientet WHERE klient_id = ?",
    [id]
  );
  return rows[0] || null;
}

export async function create({ emri, mbiemri, email, telefoni = null, qyteti }) {
  const [res] = await pool.execute(
    "INSERT INTO klientet (emri, mbiemri, email, telefoni, qyteti) VALUES (?, ?, ?, ?, ?)",
    [emri, mbiemri, email, telefoni, qyteti]
  );
  return findById(res.insertId);
}

export async function update(id, { emri, mbiemri, email, telefoni = null, qyteti }) {
  const [res] = await pool.execute(
    "UPDATE klientet SET emri = ?, mbiemri = ?, email = ?, telefoni = ?, qyteti = ? WHERE klient_id = ?",
    [emri, mbiemri, email, telefoni, qyteti, id]
  );
  if (res.affectedRows === 0) return null;
  return findById(id);
}

export async function remove(id) {
  const [res] = await pool.execute("DELETE FROM klientet WHERE klient_id = ?", [id]);
  return res.affectedRows > 0;
}
