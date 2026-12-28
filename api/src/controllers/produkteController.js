import * as svc from "../services/produkteService.js";
const wrap = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

export const list = wrap(async (req, res) => res.json(await svc.list(req.query)));
export const get = wrap(async (req, res) => res.json(await svc.get(req.params.id)));
export const create = wrap(async (req, res) => res.status(201).json(await svc.create(req.body)));
export const update = wrap(async (req, res) => res.json(await svc.update(req.params.id, req.body)));
export const remove = wrap(async (req, res) => { await svc.remove(req.params.id); res.status(204).send(); });
