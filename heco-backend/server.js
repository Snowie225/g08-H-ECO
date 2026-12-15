import "dotenv/config";
import express from "express";
import pool from "./models/connection.js";
import contentorRoutes from "./routes/contentorRoutes.js";
import municipioRoutes from "./routes/municipioRoutes.js";
import utilizadorRoutes from "./routes/utilizadorRoutes.js";
import historicoRoutes from "./routes/historicoRoutes.js";
import ocorrenciaRoutes from "./routes/ocorrenciaRoutes.js";
import notificacaoRoutes from "./routes/notificacaoRoutes.js";
import authRoutes from "./routes/authRoutes.js";
import indicadorRoutes from "./routes/indicadorRoutes.js";
import rotaRoutes from "./routes/rotaRoutes.js";

const app = express();
const porta = Number(process.env.PORT || 3000);

app.disable("x-powered-by");

app.use((req, res, next) => {
  res.header("Access-Control-Allow-Origin", "*");
  res.header(
    "Access-Control-Allow-Methods",
    "GET, POST, PUT, PATCH, DELETE, OPTIONS",
  );
  res.header("Access-Control-Allow-Headers", "Content-Type, Authorization");

  if (req.method === "OPTIONS") {
    return res.sendStatus(204);
  }

  next();
});

app.use(express.json());

app.get("/api/health", (req, res) => {
  pool.query("SELECT 1", (erro) => {
    if (erro) {
      console.error(erro);
      return res
        .status(503)
        .json({ servidor: "online", base_dados: "indisponível" });
    }

    res.json({ servidor: "online", base_dados: "ligada" });
  });
});

app.use("/api/auth", authRoutes);
app.use("/api/contentores", contentorRoutes);
app.use("/api/municipios", municipioRoutes);
app.use("/api/utilizadores", utilizadorRoutes);
app.use("/api/historico", historicoRoutes);
app.use("/api/ocorrencias", ocorrenciaRoutes);
app.use("/api/notificacoes", notificacaoRoutes);
app.use("/api/indicadores", indicadorRoutes);
app.use("/api/recolha/rota", rotaRoutes);

app.use((req, res) => {
  res.status(404).json({ erro: "Rota não encontrada." });
});

app.use((erro, req, res, next) => {
  console.error(erro);

  if (res.headersSent) {
    return next(erro);
  }

  if (erro.type === "entity.parse.failed") {
    return res
      .status(400)
      .json({ erro: "O corpo do pedido não contém JSON válido." });
  }

  res.status(500).json({ erro: "Erro interno do servidor." });
});

app.listen(porta, () => {
  console.log(`Servidor iniciado na porta ${porta}.`);
});
