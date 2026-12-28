import { Router } from "express";
import * as c from "../controllers/klienteController.js";
import { validateBody, validateId, klientSchema } from "../middleware/validate.js";

const r = Router();
r.get("/", c.list);
r.get("/:id", validateId, c.get);
r.post("/", validateBody(klientSchema), c.create);
r.put("/:id", validateId, validateBody(klientSchema), c.update);
r.delete("/:id", validateId, c.remove);
export default r;
