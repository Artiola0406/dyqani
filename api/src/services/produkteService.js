import * as repo from "../repositories/produkteRepo.js";

export const list = (q) => repo.findAll(q);
export async function get(id) {
  const row = await repo.findById(id);
  if (!row) { const e = new Error("Produkti nuk u gjet."); e.statusCode = 404; throw e; }
  return row;
}
export const create = (d) => repo.create(d);
export async function update(id, d) {
  const row = await repo.update(id, d);
  if (!row) { const e = new Error("Produkti nuk u gjet."); e.statusCode = 404; throw e; }
  return row;
}
export async function remove(id) {
  const ok = await repo.remove(id);
  if (!ok) { const e = new Error("Produkti nuk u gjet."); e.statusCode = 404; throw e; }
}
