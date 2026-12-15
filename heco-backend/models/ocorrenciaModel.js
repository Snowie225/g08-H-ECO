import pool from "./connection.js";

const consulta = `
    SELECT
        ocorrencias.id,
        ocorrencias.utilizador_id,
        utilizadores.nome AS utilizador,
        ocorrencias.contentor_id,
        contentores.tipo AS contentor,
        contentores.municipio_id,
        ocorrencias.estado_reportado,
        ocorrencias.prioridade,
        ocorrencias.descricao,
        ocorrencias.chave_armazenamento,
        ocorrencias.chave_armazenamento NOT LIKE 'teste%' AS tem_foto,
        ocorrencias.estado_validacao,
        ocorrencias.criado_em,
        (SELECT ROUND(100 * SUM(o2.estado_validacao = 'aprovada') /
          NULLIF(SUM(o2.estado_validacao <> 'pendente'), 0))
         FROM ocorrencias o2
         WHERE o2.utilizador_id = ocorrencias.utilizador_id) AS fiabilidade_autor
    FROM ocorrencias
    JOIN utilizadores ON ocorrencias.utilizador_id = utilizadores.id
    JOIN contentores ON ocorrencias.contentor_id = contentores.id
`;

const mensagens = {
  cheio: "Foi reportado um contentor cheio. É necessária recolha.",
  médio: "Foi reportado um contentor médio. Deve ser verificada a necessidade de recolha.",
};

function desfazer(conexao, erro, callback) {
  conexao.rollback(() => {
    conexao.release();
    callback(erro);
  });
}

export function listar(filtros, callback) {
  let sql = consulta;
  const condicoes = [];
  const valores = [];

  if (filtros.estado_validacao !== undefined) {
    condicoes.push("ocorrencias.estado_validacao = ?");
    valores.push(filtros.estado_validacao);
  }
  if (filtros.prioridade !== undefined) {
    condicoes.push("ocorrencias.prioridade = ?");
    valores.push(filtros.prioridade);
  }
  if (filtros.utilizador_id !== undefined && filtros.utilizador_id !== null) {
    condicoes.push("ocorrencias.utilizador_id = ?");
    valores.push(Number(filtros.utilizador_id));
  }
  if (filtros.municipio_id !== undefined && filtros.municipio_id !== null) {
    condicoes.push("contentores.municipio_id = ?");
    valores.push(Number(filtros.municipio_id));
  }

  if (condicoes.length) sql += ` WHERE ${condicoes.join(" AND ")}`;
  sql += " ORDER BY ocorrencias.criado_em DESC, ocorrencias.id DESC";
  pool.query(sql, valores, callback);
}

export function obter(id, callback) {
  pool.query(
    `${consulta} WHERE ocorrencias.id = ?`,
    [id],
    (erro, resultados) => {
      if (erro) return callback(erro);
      callback(null, resultados[0] || null);
    },
  );
}

export function criar(dados, callback) {
  pool.getConnection((erro, conexao) => {
    if (erro) return callback(erro);

    conexao.beginTransaction((erro) => {
      if (erro) {
        conexao.release();
        return callback(erro);
      }

      conexao.query(
        `SELECT id FROM ocorrencias
         WHERE contentor_id = ? AND estado_reportado = ? AND estado_validacao = 'pendente'
         LIMIT 1`,
        [dados.contentor_id, dados.estado_reportado],
        (erro, resultados) => {
          if (erro) return desfazer(conexao, erro, callback);
          if (resultados.length > 0) {
            return conexao.rollback(() => {
              conexao.release();
              const duplicado = new Error(
                "Já existe um reporte pendente com este estado para este contentor.",
              );
              duplicado.status = 409;
              callback(duplicado);
            });
          }

          conexao.query(
            `INSERT INTO ocorrencias
              (utilizador_id, contentor_id, estado_reportado, prioridade,
               descricao, chave_armazenamento)
             VALUES (?, ?, ?, ?, ?, ?)`,
            [
              dados.utilizador_id,
              dados.contentor_id,
              dados.estado_reportado,
              dados.prioridade,
              dados.descricao,
              dados.chave_armazenamento,
            ],
            (erro, resultado) => {
              if (erro) return desfazer(conexao, erro, callback);
              const id = resultado.insertId;

              conexao.query(
                "UPDATE contentores SET verificado = 0 WHERE id = ?",
                [dados.contentor_id],
                (erro) => {
                  if (erro) return desfazer(conexao, erro, callback);

                  const mensagem = mensagens[dados.estado_reportado];
                  const terminar = () => {
                    conexao.commit((erro) => {
                      if (erro) return desfazer(conexao, erro, callback);
                      conexao.release();
                      obter(id, callback);
                    });
                  };

                  if (!mensagem) return terminar();
                  conexao.query(
                    "INSERT INTO notificacoes (contentor_id, mensagem) VALUES (?, ?)",
                    [dados.contentor_id, mensagem],
                    (erro) => (erro ? desfazer(conexao, erro, callback) : terminar()),
                  );
                },
              );
            },
          );
        },
      );
    });
  });
}

export function atualizarEstado(id, estado, callback) {
  pool.getConnection((erro, conexao) => {
    if (erro) return callback(erro);

    conexao.beginTransaction((erro) => {
      if (erro) {
        conexao.release();
        return callback(erro);
      }

      conexao.query(
        `SELECT contentor_id, utilizador_id, estado_reportado, estado_validacao
         FROM ocorrencias WHERE id = ? FOR UPDATE`,
        [id],
        (erro, resultados) => {
          if (erro) return desfazer(conexao, erro, callback);
          if (!resultados.length) {
            return conexao.rollback(() => {
              conexao.release();
              callback(null, null);
            });
          }

          const ocorrencia = resultados[0];
          conexao.query(
            "UPDATE ocorrencias SET estado_validacao = ? WHERE id = ?",
            [estado, id],
            (erro) => {
              if (erro) return desfazer(conexao, erro, callback);

              const terminar = () => {
                const mensagem = estado === "aprovada"
                  ? "Um reporte deste contentor foi aprovado e o estado foi actualizado."
                  : "Um reporte deste contentor foi rejeitado após validação no local.";

                conexao.query(
                  "INSERT INTO notificacoes (contentor_id, mensagem) VALUES (?, ?)",
                  [ocorrencia.contentor_id, mensagem],
                  (erro) => {
                    if (erro) return desfazer(conexao, erro, callback);
                    conexao.commit((erro) => {
                      if (erro) return desfazer(conexao, erro, callback);
                      conexao.release();
                      obter(id, callback);
                    });
                  },
                );
              };

              if (estado !== "aprovada" && estado !== "rejeitada") return terminar();
              conexao.query(
                "UPDATE contentores SET verificado = 1 WHERE id = ?",
                [ocorrencia.contentor_id],
                (erro) => {
                  if (erro) return desfazer(conexao, erro, callback);
                  if (estado !== "aprovada") return terminar();

                  conexao.query(
                    "SELECT estado_atual FROM contentores WHERE id = ? FOR UPDATE",
                    [ocorrencia.contentor_id],
                    (erro, contentores) => {
                      if (erro) return desfazer(conexao, erro, callback);
                      if (!contentores.length || contentores[0].estado_atual === ocorrencia.estado_reportado) {
                        return terminar();
                      }

                      conexao.query(
                        "UPDATE contentores SET estado_atual = ? WHERE id = ?",
                        [ocorrencia.estado_reportado, ocorrencia.contentor_id],
                        (erro) => {
                          if (erro) return desfazer(conexao, erro, callback);
                          conexao.query(
                            "INSERT INTO historico_contentores (contentor_id, estado) VALUES (?, ?)",
                            [ocorrencia.contentor_id, ocorrencia.estado_reportado],
                            (erro) => (erro ? desfazer(conexao, erro, callback) : terminar()),
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        },
      );
    });
  });
}

export function remover(id, callback) {
  pool.query(
    "DELETE FROM ocorrencias WHERE id = ?",
    [id],
    (erro, resultado) => {
      if (erro) return callback(erro);
      callback(null, resultado.affectedRows > 0);
    },
  );
}

export function reporteRecente(utilizadorId, contentorId, minutos, callback) {
  pool.query(
    `SELECT id FROM ocorrencias
     WHERE utilizador_id = ? AND contentor_id = ?
       AND criado_em > NOW() - INTERVAL ? MINUTE
     LIMIT 1`,
    [utilizadorId, contentorId, minutos],
    (erro, linhas) => (erro ? callback(erro) : callback(null, linhas.length > 0)),
  );
}
