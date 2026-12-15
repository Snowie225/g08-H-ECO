import { Router } from "express";
import * as indicadorController from "../controllers/indicadorController.js";
import { exigirLogin, exigirTipo } from "../middleware/autenticacao.js";

const router = Router();
router.get("/", exigirLogin, exigirTipo("administrador", "gestor municipal", "operador"), indicadorController.obter);
export default router;
