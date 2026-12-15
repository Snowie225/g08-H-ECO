import pool from "./connection.js";

const consulta = `
    SELECT
        historico_contentores.id,
        historico_contentores.contentor_id,
        historico_contentores.estado,
        historico_contentores.criado_em,
        contentores.tipo,
        municipios.nome AS municipio
    FROM historico_contentores
    JOIN contentores ON historico_contentores.contentor_id = contentores.id
    JOIN municipios ON contentores.municipio_id = municipios.id
`;

export function listar(callback) {
  pool.query(
    `${consulta} ORDER BY historico_contentores.criado_em DESC`,
    callback,
  );
}

export function porContentor(id, callback) {
  const sql = `${consulta} WHERE historico_contentores.contentor_id = ? ORDER BY historico_contentores.criado_em DESC`;
  pool.query(sql, [id], callback);
}
