import { Router } from "express";
import * as utilizadorController from "../controllers/utilizadorController.js";
import { exigirLogin, exigirTipo } from "../middleware/autenticacao.js";

const router = Router();
const admin = [exigirLogin, exigirTipo("administrador")];

const gestao = [exigirLogin, exigirTipo("administrador", "gestor municipal")];

router.get("/", ...gestao, utilizadorController.listar);
router.get("/:id", exigirLogin, utilizadorController.obter);
router.post("/", ...admin, utilizadorController.criar);
router.put("/:id", ...admin, utilizadorController.atualizar);
router.put(
  "/:id/palavra-passe",
  exigirLogin,
  utilizadorController.alterarPalavraPasse,
);
router.delete("/:id", ...admin, utilizadorController.remover);

export default router;
