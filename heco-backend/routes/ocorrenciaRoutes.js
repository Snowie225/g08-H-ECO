import { Router } from "express";
import * as ocorrenciaController from "../controllers/ocorrenciaController.js";
import { exigirLogin, exigirTipo } from "../middleware/autenticacao.js";
import { receberFoto } from "../middleware/upload.js";

const router = Router();
const validacao = [
  exigirLogin,
  exigirTipo("administrador", "gestor municipal", "operador"),
];
const gestao = [exigirLogin, exigirTipo("administrador", "gestor municipal")];

router.get("/", exigirLogin, ocorrenciaController.listar);
router.get("/:id", exigirLogin, ocorrenciaController.obter);
router.get("/:id/foto", exigirLogin, ocorrenciaController.foto);
router.post("/", exigirLogin, receberFoto, ocorrenciaController.criar);
router.patch("/:id/estado", ...validacao, ocorrenciaController.atualizarEstado);
router.delete("/:id", ...gestao, ocorrenciaController.remover);

export default router;
