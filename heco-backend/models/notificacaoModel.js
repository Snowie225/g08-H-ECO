import pool from "./connection.js";

const consulta = `
    SELECT
        notificacoes.id,
        notificacoes.contentor_id,
        notificacoes.mensagem,
        notificacoes.entregue_em,
        notificacoes.criado_em,
        contentores.tipo AS contentor,
        municipios.id AS municipio_id,
        municipios.nome AS municipio
    FROM notificacoes
    JOIN contentores ON notificacoes.contentor_id = contentores.id
    JOIN municipios ON contentores.municipio_id = municipios.id
`;

export function listar(utilizador, callback) {
  pool.query(
    `${consulta} WHERE contentores.municipio_id = ?
     ORDER BY notificacoes.criado_em DESC LIMIT 100`,
    [utilizador.municipio_id],
    callback,
  );
}

export function obter(id, municipioId, callback) {
  pool.query(
    `${consulta} WHERE notificacoes.id = ? AND contentores.municipio_id = ?`,
    [id, municipioId],
    (erro, resultados) => {
      if (erro) return callback(erro);
      callback(null, resultados[0] || null);
    },
  );
}

export function criar(dados, municipioId, callback) {
  pool.query(
    `INSERT INTO notificacoes (contentor_id, mensagem)
     SELECT id, ? FROM contentores
     WHERE id = ? AND municipio_id = ?`,
    [dados.mensagem, dados.contentor_id, municipioId],
    (erro, resultado) => {
      if (erro) return callback(erro);
      if (!resultado.affectedRows) return callback(null, null);
      obter(resultado.insertId, municipioId, callback);
    },
  );
}

export function marcarEntregue(id, municipioId, callback) {
  pool.query(
    `UPDATE notificacoes n
     JOIN contentores c ON c.id = n.contentor_id
     SET n.entregue_em = CURRENT_TIMESTAMP
     WHERE n.id = ? AND c.municipio_id = ?`,
    [id, municipioId],
    (erro, resultado) => {
      if (erro) return callback(erro);
      obter(id, municipioId, callback);
    },
  );
}

export function remover(id, municipioId, callback) {
  pool.query(
    `DELETE n FROM notificacoes n
     JOIN contentores c ON c.id = n.contentor_id
     WHERE n.id = ? AND c.municipio_id = ?`,
    [id, municipioId],
    (erro, resultado) => {
      if (erro) return callback(erro);
      callback(null, resultado.affectedRows > 0);
    },
  );
}
