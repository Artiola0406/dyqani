import * as svc from "../services/shitjetService.js";
const wrap = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

export const create = wrap(async (req, res) => res.status(201).json(await svc.create(req.body)));
