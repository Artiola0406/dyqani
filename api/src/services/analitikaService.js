import { getKpis, getCharts } from "../repositories/analitikaRepo.js";
export const kpis = (f) => getKpis(f);
export const charts = (f) => getCharts(f);
