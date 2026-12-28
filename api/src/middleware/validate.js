import { z } from "zod";

const positiveIntId = z.coerce.number().int().positive();

export const produktSchema = z.object({
  emri: z.string().trim().min(2),
  cmimi: z.coerce.number().positive(),
  kategori_id: z.coerce.number().int().positive().nullable().optional(),
  sku: z.string().trim().min(2).optional(),
  garancia_muaj: z.coerce.number().int().min(0).default(12),
  aktiv: z.coerce.number().int().min(0).max(1).default(1)
});

export const klientSchema = z.object({
  emri: z.string().trim().min(2),
  mbiemri: z.string().trim().min(2),
  email: z.string().trim().email(),
  telefoni: z.string().trim().min(4).nullable().optional(),
  qyteti: z.string().trim().min(2)
});

export const shitjeSchema = z.object({
  dege_id: positiveIntId,
  klient_id: positiveIntId,
  punonjes_id: positiveIntId,
  artikuj: z.array(
    z.object({
      produkti_id: positiveIntId,
      sasia: z.coerce.number().int().positive()
    })
  ).min(1)
});

export function validateId(req, res, next) {
  const parsed = positiveIntId.safeParse(req.params.id);
  if (!parsed.success) {
    return res.status(400).json({ error: "ID duhet te jete numer i plote pozitiv." });
  }
  req.params.id = parsed.data;
  next();
}

export function validateBody(schema) {
  return (req, res, next) => {
    const parsed = schema.safeParse(req.body);
    if (!parsed.success) {
      return res.status(400).json({
        error: "Validimi deshtoi.",
        details: parsed.error.issues.map((i) => `${i.path.join(".")}: ${i.message}`)
      });
    }
    req.body = parsed.data;
    next();
  };
}
