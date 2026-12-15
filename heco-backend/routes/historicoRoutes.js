import { Router } from "express";
import * as historicoController from "../controllers/historicoController.js";

const router = Router();

router.get("/", historicoController.listar);
router.get("/contentor/:id", historicoController.porContentor);

export default router;
