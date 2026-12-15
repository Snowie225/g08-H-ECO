import { Router } from "express";
import * as municipioController from "../controllers/municipioController.js";

const router = Router();

router.get("/", municipioController.listar);
router.get("/:id", municipioController.obter);
router.get("/:id/contentores", municipioController.contentores);
router.get("/:id/tipos", municipioController.tipos);

export default router;
