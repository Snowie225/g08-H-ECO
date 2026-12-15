import pool from "./connection.js";

const consulta = `
    SELECT
        municipios.id,
        municipios.distrito_id,
        municipios.nome,
        ST_AsGeoJSON(municipios.limite) AS limite,
        municipios.criado_em,
        municipios.atualizado_em,
        distritos.nome AS distrito
    FROM municipios
    JOIN distritos ON municipios.distrito_id = distritos.id
`;

function converter(resultados) {
  return resultados.map((municipio) => ({
    ...municipio,
    limite: municipio.limite ? JSON.parse(municipio.limite) : null,
  }));
}

export function listar(callback) {
  pool.query(`${consulta} ORDER BY municipios.id`, (erro, resultados) => {
    if (erro) {
      return callback(erro);
    }

    try {
      callback(null, converter(resultados));
    } catch (erro) {
      callback(erro);
    }
  });
}

export function obter(id, callback) {
  pool.query(
    `${consulta} WHERE municipios.id = ?`,
    [id],
    (erro, resultados) => {
      if (erro) {
        return callback(erro);
      }

      try {
        callback(null, converter(resultados)[0] || null);
      } catch (erro) {
        callback(erro);
      }
    },
  );
}
