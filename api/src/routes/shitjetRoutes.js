import { Router } from "express";
import * as c from "../controllers/shitjetController.js";
import { validateBody, shitjeSchema } from "../middleware/validate.js";

const r = Router();
r.post("/", validateBody(shitjeSchema), c.create);
export default r;
