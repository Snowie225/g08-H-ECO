import { Router } from "express";
import * as notificacaoController from "../controllers/notificacaoController.js";
import { exigirLogin, exigirTipo } from "../middleware/autenticacao.js";

const router = Router();
const equipa = [
  exigirLogin,
  exigirTipo("administrador", "gestor municipal", "operador"),
];

router.get("/", exigirLogin, notificacaoController.listar);
router.get("/:id", ...equipa, notificacaoController.obter);
router.post("/", ...equipa, notificacaoController.criar);
router.patch("/:id/entrega", ...equipa, notificacaoController.marcarEntregue);
router.delete("/:id", ...equipa, notificacaoController.remover);

export default router;
