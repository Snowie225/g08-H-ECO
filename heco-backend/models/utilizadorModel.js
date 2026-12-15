import { randomBytes, scrypt, timingSafeEqual } from "node:crypto";
import pool from "./connection.js";

const consulta = `
    SELECT
        utilizadores.id,
        utilizadores.municipio_id,
        utilizadores.nome,
        utilizadores.email,
        utilizadores.tipo,
        utilizadores.ativo,
        utilizadores.criado_em,
        utilizadores.atualizado_em,
        municipios.nome AS municipio
    FROM utilizadores
    LEFT JOIN municipios ON utilizadores.municipio_id = municipios.id
`;

function criarHash(palavraPasse, callback) {
  const salt = randomBytes(16).toString("hex");

  scrypt(palavraPasse, salt, 64, (erro, hash) => {
    if (erro) {
      return callback(erro);
    }

    callback(null, `${salt}:${hash.toString("hex")}`);
  });
}

function verificarEmail(email, id, callback) {
  let sql = "SELECT id FROM utilizadores WHERE email = ?";
  const valores = [email];

  if (id !== undefined) {
    sql += " AND id <> ?";
    valores.push(id);
  }

  pool.query(sql, valores, (erro, resultados) => {
    if (erro) {
      return callback(erro);
    }

    if (resultados.length) {
      const erro = new Error("O email já está registado.");
      erro.code = "EMAIL_EXISTENTE";
      return callback(erro);
    }

    callback(null);
  });
}

export function listar(callback) {
  pool.query(`${consulta} ORDER BY utilizadores.id`, callback);
}

export function obter(id, callback) {
  pool.query(
    `${consulta} WHERE utilizadores.id = ?`,
    [id],
    (erro, resultados) => {
      if (erro) {
        return callback(erro);
      }

      callback(null, resultados[0] || null);
    },
  );
}

export function criar(dados, callback) {
  verificarEmail(dados.email, undefined, (erro) => {
    if (erro) {
      return callback(erro);
    }

    criarHash(dados.palavra_passe, (erro, hash) => {
      if (erro) {
        return callback(erro);
      }

      const tipoUtilizador = dados.tipo || "cidadão";

      const sql = `
                INSERT INTO utilizadores
                (municipio_id, nome, email, hash_palavra_passe, tipo)
                VALUES (?, ?, ?, ?, ?)
            `;

      pool.query(
        sql,
        [dados.municipio_id, dados.nome, dados.email, hash, tipoUtilizador],
        (erro, resultado) => {
          if (erro) {
            return callback(erro);
          }

          obter(resultado.insertId, callback);
        },
      );
    });
  });
}

export function atualizar(id, dados, callback) {
  verificarEmail(dados.email, id, (erro) => {
    if (erro) {
      return callback(erro);
    }

    const sql = `
            UPDATE utilizadores
            SET municipio_id = ?, nome = ?, email = ?, tipo = ?, ativo = ?
            WHERE id = ?
        `;

    pool.query(
      sql,
      [
        dados.municipio_id,
        dados.nome,
        dados.email,
        dados.tipo,
        dados.ativo,
        id,
      ],
      (erro) => {
        if (erro) {
          return callback(erro);
        }

        obter(id, callback);
      },
    );
  });
}

export function remover(id, callback) {
  pool.query(
    "DELETE FROM utilizadores WHERE id = ?",
    [id],
    (erro, resultado) => {
      if (erro) {
        return callback(erro);
      }

      callback(null, resultado.affectedRows > 0);
    },
  );
}

export function autenticar(email, palavraPasse, callback) {
  pool.query(
    "SELECT id, hash_palavra_passe, ativo FROM utilizadores WHERE email = ?",
    [email],
    (erro, resultados) => {
      if (erro) {
        return callback(erro);
      }
      const registo = resultados[0];
      if (!registo || !registo.ativo || !registo.hash_palavra_passe) {
        return callback(null, null);
      }

      const partes = registo.hash_palavra_passe.split(":");

      if (partes.length === 1) {
        const recebido = Buffer.from(palavraPasse, "utf8");
        const guardado = Buffer.from(registo.hash_palavra_passe, "utf8");
        if (
          recebido.length !== guardado.length ||
          !timingSafeEqual(recebido, guardado)
        ) {
          return callback(null, null);
        }
        return definirPalavraPasse(registo.id, palavraPasse, (falha) => {
          if (falha) return callback(falha);
          obter(registo.id, callback);
        });
      }

      const [salt, hashGuardado] = partes;
      if (!salt || !hashGuardado) return callback(null, null);

      scrypt(palavraPasse, salt, 64, (falha, hash) => {
        if (falha) return callback(falha);
        try {
          const esperado = Buffer.from(hashGuardado, "hex");
          if (
            esperado.length !== hash.length ||
            !timingSafeEqual(esperado, hash)
          ) {
            return callback(null, null);
          }
          obter(registo.id, callback);
        } catch (_) {
          return callback(null, null);
        }
      });
    },
  );
}

export function definirPalavraPasse(id, palavraPasse, callback) {
  criarHash(palavraPasse, (erro, hash) => {
    if (erro) {
      return callback(erro);
    }

    pool.query(
      "UPDATE utilizadores SET hash_palavra_passe = ? WHERE id = ?",
      [hash, id],
      (erro, resultado) => {
        if (erro) {
          return callback(erro);
        }

        callback(null, resultado.affectedRows > 0);
      },
    );
  });
}

export function anonimizar(id, callback) {
  const hashInutilizavel = randomBytes(32).toString("hex");
  pool.getConnection((erro, conexao) => {
    if (erro) return callback(erro);
    conexao.beginTransaction((falha) => {
      if (falha) {
        conexao.release();
        return callback(falha);
      }

      conexao.query(
        "UPDATE ocorrencias SET descricao = NULL WHERE utilizador_id = ?",
        [id],
        (falha) => {
          if (falha) {
            return conexao.rollback(() => {
              conexao.release();
              callback(falha);
            });
          }

          conexao.query(
            `UPDATE utilizadores
                SET nome = 'Utilizador removido',
                    email = CONCAT('removido-', id, '@heco.invalid'),
                    hash_palavra_passe = ?,
                    ativo = 0
              WHERE id = ?`,
            [hashInutilizavel, id],
            (falha, resultado) => {
              if (falha) {
                return conexao.rollback(() => {
                  conexao.release();
                  callback(falha);
                });
              }

              conexao.commit((falhaCommit) => {
                if (falhaCommit) {
                  return conexao.rollback(() => {
                    conexao.release();
                    callback(falhaCommit);
                  });
                }
                conexao.release();
                callback(null, resultado.affectedRows > 0);
              });
            },
          );
        },
      );
    });
  });
}
