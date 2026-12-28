import { Router } from "express";
import * as c from "../controllers/produkteController.js";
import { validateBody, validateId, produktSchema } from "../middleware/validate.js";

const r = Router();
r.get("/", c.list);
r.get("/:id", validateId, c.get);
r.post("/", validateBody(produktSchema), c.create);
r.put("/:id", validateId, validateBody(produktSchema), c.update);
r.delete("/:id", validateId, c.remove);
export default r;
