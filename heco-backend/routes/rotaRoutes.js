import { Router } from "express";
import { calcular } from "../controllers/rotaController.js";
import { exigirLogin, exigirTipo } from "../middleware/autenticacao.js";

const router = Router();

router.post(
  "/",
  exigirLogin,
  exigirTipo("administrador", "gestor municipal", "operador"),
  calcular,
);

export default router;
