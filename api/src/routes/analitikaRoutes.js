import { Router } from "express";
import * as c from "../controllers/analitikaController.js";

const r = Router();
r.get("/kpi", c.kpis);
r.get("/grafiket", c.charts);
export default r;
