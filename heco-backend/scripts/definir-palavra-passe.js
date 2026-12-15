import "dotenv/config";
import readline from "node:readline";
import pool from "../models/connection.js";
import * as utilizadorModel from "../models/utilizadorModel.js";

const leitor = readline.createInterface({
  input: process.stdin,
  output: process.stdout,
});

function perguntar(texto) {
  return new Promise((resolver) => leitor.question(texto, resolver));
}

const email = (await perguntar("Email do utilizador: ")).trim().toLowerCase();
const palavraPasse = await perguntar(
  "Nova palavra-passe (mínimo 8 caracteres): ",
);
leitor.close();

if (palavraPasse.length < 8) {
  console.error("A palavra-passe deve ter pelo menos 8 caracteres.");
  pool.end();
  process.exit(1);
}

pool.query(
  "SELECT id FROM utilizadores WHERE email = ?",
  [email],
  (erro, resultados) => {
    if (erro || !resultados.length) {
      console.error(
        erro
          ? "Erro ao consultar a base de dados."
          : "Utilizador não encontrado.",
      );
      pool.end();
      process.exit(1);
    }

    utilizadorModel.definirPalavraPasse(
      resultados[0].id,
      palavraPasse,
      (erro) => {
        console.log(
          erro ? "Erro ao guardar a palavra-passe." : "Palavra-passe guardada.",
        );
        pool.end();
      },
    );
  },
);
