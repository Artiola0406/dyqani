import { Router } from "express";
import produkteRoutes from "./produkteRoutes.js";
import klienteRoutes from "./klienteRoutes.js";
import shitjetRoutes from "./shitjetRoutes.js";
import analitikaRoutes from "./analitikaRoutes.js";

const router = Router();
router.use("/produkte", produkteRoutes);
router.use("/kliente", klienteRoutes);
router.use("/shitjet", shitjetRoutes);
router.use("/analitika", analitikaRoutes);
export default router;
