import { mkdirSync } from "node:fs";
import { randomBytes } from "node:crypto";
import path from "node:path";
import multer from "multer";

export const pastaFotos = path.resolve(process.env.PASTA_FOTOS || "uploads");
mkdirSync(pastaFotos, { recursive: true });

const extensoes = { "image/jpeg": ".jpg", "image/png": ".png", "image/heic": ".heic", "image/webp": ".webp" };

const envio = multer({
  storage: multer.diskStorage({
    destination: pastaFotos,
    filename: (req, ficheiro, cb) => cb(null, randomBytes(16).toString("hex") + (extensoes[ficheiro.mimetype] || ".jpg")),
  }),
  limits: { fileSize: 8 * 1024 * 1024, files: 1 },
  fileFilter: (req, ficheiro, cb) => {
    if (extensoes[ficheiro.mimetype]) return cb(null, true);
    const e = new Error("A fotografia tem de ser JPEG, PNG, HEIC ou WebP.");
    e.status = 400;
    cb(e);
  },
}).single("foto");

export function receberFoto(req, res, next) {
  envio(req, res, (erro) => {
    if (!erro) return next();
    const estado = erro.code === "LIMIT_FILE_SIZE" ? 413 : erro.status || 400;
    const mensagem = erro.code === "LIMIT_FILE_SIZE" ? "A fotografia tem mais de 8 MB." : erro.message;
    res.status(estado).json({ erro: mensagem, mensagem });
  });
}
