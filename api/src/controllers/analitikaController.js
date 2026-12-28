import * as svc from "../services/analitikaService.js";
const wrap = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

const pick = (q) => ({ dataNga: q.dataNga, dataDeri: q.dataDeri, degaId: q.degaId });
export const kpis = wrap(async (req, res) => res.json(await svc.kpis(pick(req.query))));
export const charts = wrap(async (req, res) => res.json(await svc.charts(pick(req.query))));
