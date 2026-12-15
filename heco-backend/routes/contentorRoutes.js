import { Router } from "express";
import * as contentorController from "../controllers/contentorController.js";
import { exigirLogin, exigirTipo } from "../middleware/autenticacao.js";

const router = Router();
const gestao = [exigirLogin, exigirTipo("administrador", "gestor municipal")];
const recolha = [
  exigirLogin,
  exigirTipo("administrador", "gestor municipal", "operador"),
];

router.get("/", contentorController.listar);
router.get("/codigo/:codigo", contentorController.obterPorCodigo);
router.get("/:id", contentorController.obter);
router.get("/:id/previsao", contentorController.previsao);
router.post("/", ...gestao, contentorController.criar);
router.put("/:id", ...gestao, contentorController.atualizar);
router.patch("/:id/estado", ...recolha, contentorController.atualizarEstado);
router.delete("/:id", ...gestao, contentorController.remover);

export default router;
