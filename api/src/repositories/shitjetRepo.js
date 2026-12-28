import pool from "../config/db.js";

export async function createSaleTransaction({ dege_id, klient_id, punonjes_id, artikuj }) {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();

    let totali = 0;
    const rreshta = [];

    for (const item of artikuj) {
      const [prodRows] = await conn.execute(
        "SELECT produkt_id, emri, cmimi FROM produktet WHERE produkt_id = ?",
        [item.produkti_id]
      );
      const prod = prodRows[0];
      if (!prod) {
        const err = new Error(`Produkti me ID ${item.produkti_id} nuk ekziston.`);
        err.statusCode = 404;
        throw err;
      }

      const [stockRows] = await conn.execute(
        "SELECT sasia FROM stoku WHERE dege_id = ? AND produkt_id = ? FOR UPDATE",
        [dege_id, item.produkti_id]
      );
      const stokuAktual = stockRows[0]?.sasia ?? 0;
      if (stokuAktual < item.sasia) {
        const err = new Error(`Stok i pamjaftueshem per '${prod.emri}' ne degen ${dege_id}.`);
        err.statusCode = 409;
        throw err;
      }

      const cmimiNjesi = Number(prod.cmimi);
      const zbritja = 0;
      totali += cmimiNjesi * item.sasia;
      rreshta.push({ produkt_id: prod.produkt_id, sasia: item.sasia, cmimi_njesi: cmimiNjesi, zbritja });

      await conn.execute(
        "UPDATE stoku SET sasia = sasia - ? WHERE dege_id = ? AND produkt_id = ?",
        [item.sasia, dege_id, prod.produkt_id]
      );
    }

    const [shitjeRes] = await conn.execute(
      "INSERT INTO shitjet (klient_id, punonjes_id, dege_id, data_shitjes, statusi) VALUES (?, ?, ?, NOW(), 'e_papaguar')",
      [klient_id, punonjes_id, dege_id]
    );
    const shitjaId = shitjeRes.insertId;

    for (const r of rreshta) {
      await conn.execute(
        "INSERT INTO artikujt_shitjes (shitje_id, produkt_id, sasia, cmimi_njesi, zbritja) VALUES (?, ?, ?, ?, ?)",
        [shitjaId, r.produkt_id, r.sasia, r.cmimi_njesi, r.zbritja]
      );
    }

    await conn.commit();
    return {
      shitje_id: shitjaId,
      dege_id,
      klient_id,
      punonjes_id,
      statusi: "e_papaguar",
      totali: Number(totali.toFixed(2)),
      artikuj: rreshta
    };
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}
