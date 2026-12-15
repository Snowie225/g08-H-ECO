import { Router } from "express";
import * as authController from "../controllers/authController.js";
import { exigirLogin } from "../middleware/autenticacao.js";

const router = Router();

router.post("/registo", authController.registar);
router.post("/entrar", authController.entrar);
router.get("/eu", exigirLogin, authController.eu);
router.delete("/eu", exigirLogin, authController.eliminarConta);

export default router;
