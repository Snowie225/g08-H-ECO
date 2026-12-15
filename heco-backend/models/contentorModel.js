import pool from "./connection.js";

const consulta = `
    SELECT
        contentores.*,
        CONCAT('HECO-', LPAD(contentores.id, 4, '0')) AS codigo,
        municipios.nome AS municipio
    FROM contentores
    JOIN municipios ON contentores.municipio_id = municipios.id
`;

function desfazer(conexao, erro, callback) {
  conexao.rollback(() => {
    conexao.release();
    callback(erro);
  });
}

export function listar(filtros, callback) {
  let sql = consulta;
  const valores = [];
  const condicoes = [];

  if (filtros.municipio_id !== undefined) {
    condicoes.push("contentores.municipio_id = ?");
    valores.push(filtros.municipio_id);
  }
  if (filtros.estado !== undefined) {
    condicoes.push("contentores.estado_atual = ?");
    valores.push(filtros.estado);
  }
  if (filtros.tipo !== undefined) {
    condicoes.push("contentores.tipo = ?");
    valores.push(filtros.tipo);
  }

  if (condicoes.length) sql += ` WHERE ${condicoes.join(" AND ")}`;
  sql += " ORDER BY contentores.id";
  pool.query(sql, valores, callback);
}

export function obter(id, callback) {
  pool.query(
    `${consulta} WHERE contentores.id = ?`,
    [id],
    (erro, resultados) => {
      if (erro) return callback(erro);
      callback(null, resultados[0] || null);
    },
  );
}

export function obterPorCodigo(codigo, callback) {
  const correspondencia = /^HECO-(\d{4,})$/.exec(String(codigo || "").toUpperCase());
  if (!correspondencia) return callback(null, null);
  obter(Number(correspondencia[1]), callback);
}

export function tipos(municipioId, callback) {
  pool.query(
    "SELECT DISTINCT tipo FROM contentores WHERE municipio_id = ? ORDER BY tipo",
    [municipioId],
    (erro, linhas) =>
      (erro ? callback(erro) : callback(null, linhas.map((linha) => linha.tipo))),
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
        `INSERT INTO contentores
          (municipio_id, tipo, estado_atual, latitude, longitude, verificado)
         VALUES (?, ?, ?, ?, ?, 1)`,
        [
          dados.municipio_id,
          dados.tipo,
          dados.estado_atual,
          dados.latitude,
          dados.longitude,
        ],
        (erro, resultado) => {
          if (erro) return desfazer(conexao, erro, callback);
          const id = resultado.insertId;

          conexao.query(
            "INSERT INTO historico_contentores (contentor_id, estado) VALUES (?, ?)",
            [id, dados.estado_atual],
            (erro) => {
              if (erro) return desfazer(conexao, erro, callback);
              conexao.commit((erro) => {
                if (erro) return desfazer(conexao, erro, callback);
                conexao.release();
                obter(id, callback);
              });
            },
          );
        },
      );
    });
  });
}

export function atualizar(id, dados, callback) {
  pool.getConnection((erro, conexao) => {
    if (erro) return callback(erro);

    conexao.beginTransaction((erro) => {
      if (erro) {
        conexao.release();
        return callback(erro);
      }

      conexao.query(
        "SELECT estado_atual FROM contentores WHERE id = ? FOR UPDATE",
        [id],
        (erro, resultados) => {
          if (erro) return desfazer(conexao, erro, callback);
          if (!resultados.length) {
            return conexao.rollback(() => {
              conexao.release();
              callback(null, null);
            });
          }

          const estadoAnterior = resultados[0].estado_atual;
          conexao.query(
            `UPDATE contentores
             SET municipio_id = ?, tipo = ?, estado_atual = ?,
                 latitude = ?, longitude = ?, verificado = 1
             WHERE id = ?`,
            [
              dados.municipio_id,
              dados.tipo,
              dados.estado_atual,
              dados.latitude,
              dados.longitude,
              id,
            ],
            (erro) => {
              if (erro) return desfazer(conexao, erro, callback);

              const terminar = () => {
                conexao.commit((erro) => {
                  if (erro) return desfazer(conexao, erro, callback);
                  conexao.release();
                  obter(id, callback);
                });
              };

              if (estadoAnterior === dados.estado_atual) return terminar();
              conexao.query(
                "INSERT INTO historico_contentores (contentor_id, estado) VALUES (?, ?)",
                [id, dados.estado_atual],
                (erro) => (erro ? desfazer(conexao, erro, callback) : terminar()),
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
        "SELECT estado_atual FROM contentores WHERE id = ? FOR UPDATE",
        [id],
        (erro, resultados) => {
          if (erro) return desfazer(conexao, erro, callback);
          if (!resultados.length) {
            return conexao.rollback(() => {
              conexao.release();
              callback(null, null);
            });
          }

          const estadoAnterior = resultados[0].estado_atual;
          conexao.query(
            "UPDATE contentores SET estado_atual = ?, verificado = 1 WHERE id = ?",
            [estado, id],
            (erro) => {
              if (erro) return desfazer(conexao, erro, callback);

              const terminar = () => {
                conexao.commit((erro) => {
                  if (erro) return desfazer(conexao, erro, callback);
                  conexao.release();
                  obter(id, callback);
                });
              };

              if (estadoAnterior === estado) return terminar();
              conexao.query(
                "INSERT INTO historico_contentores (contentor_id, estado) VALUES (?, ?)",
                [id, estado],
                (erro) => (erro ? desfazer(conexao, erro, callback) : terminar()),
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
    "DELETE FROM contentores WHERE id = ?",
    [id],
    (erro, resultado) => {
      if (erro) return callback(erro);
      callback(null, resultado.affectedRows > 0);
    },
  );
}
