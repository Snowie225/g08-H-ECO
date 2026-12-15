export function responderErro(res, erro, mensagem) {
  console.error(erro);

  if (erro.code === "ER_NO_REFERENCED_ROW_2") {
    return res.status(400).json({ erro: "O registo associado não existe." });
  }

  if (erro.code === "ER_ROW_IS_REFERENCED_2") {
    return res
      .status(409)
      .json({ erro: "Este registo está a ser utilizado noutros registos." });
  }

  if (erro.code === "EMAIL_EXISTENTE") {
    return res.status(409).json({ erro: "Este email já está registado." });
  }

  res.status(500).json({ erro: mensagem });
}

export function obterId(req, res) {
  const id = Number(req.params.id);

  if (!Number.isInteger(id) || id < 1) {
    res.status(400).json({ erro: "ID inválido." });
    return null;
  }

  return id;
}
