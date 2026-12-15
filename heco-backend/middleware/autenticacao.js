import { lerToken } from "../controllers/token.js";
import * as utilizadorModel from "../models/utilizadorModel.js";

export function exigirLogin(req, res, next) {
  const cabecalho = req.headers.authorization || "";
  const id = lerToken(
    cabecalho.startsWith("Bearer ") ? cabecalho.slice(7) : null,
  );

  if (id === null) {
    return res
      .status(401)
      .json({ erro: "Sessão inválida ou expirada. Inicie sessão." });
  }

  utilizadorModel.obter(id, (erro, utilizador) => {
    if (erro) {
      console.error(erro);
      return res.status(500).json({ erro: "Erro ao validar a sessão." });
    }

    if (!utilizador || !utilizador.ativo) {
      return res
        .status(401)
        .json({ erro: "Sessão inválida ou expirada. Inicie sessão." });
    }

    req.utilizador = utilizador;
    next();
  });
}

export function exigirTipo(...tipos) {
  return (req, res, next) => {
    if (!tipos.includes(req.utilizador.tipo)) {
      return res
        .status(403)
        .json({ erro: "Não tem permissão para esta operação." });
    }
    next();
  };
}
