// Teste de integração da API: corre contra uma base criada com create.sql + populate.sql.
// Uso: API=http://localhost:3010/api node scripts/testar-api.mjs
import { readFileSync, writeFileSync } from "node:fs";
const API = process.env.API || "http://localhost:3000/api";
const foto = readFileSync(new URL("../test/foto-teste.jpg", import.meta.url));
const log = [];
let ok = 0;

async function pedir(nome, metodo, caminho, { corpo, token, form, esperado }) {
  const headers = {};
  if (token) headers.Authorization = `Bearer ${token}`;
  let body;
  if (form) {
    body = new FormData();
    for (const [k, v] of Object.entries(form)) {
      if (k === "foto") body.append("foto", new Blob([foto], { type: "image/jpeg" }), "foto.jpg");
      else body.append(k, String(v));
    }
  } else if (corpo !== undefined) {
    headers["Content-Type"] = "application/json";
    body = JSON.stringify(corpo);
  }
  const r = await fetch(API + caminho, { method: metodo, headers, body });
  const tipo = r.headers.get("content-type") || "";
  const dados = tipo.includes("json") ? await r.json() : null;
  const passou = r.status === esperado;
  ok += passou;
  log.push({ nome, metodo, caminho, codigo: r.status, esperado, passou, resposta: dados });
  console.log(passou ? "ok  " : "FALHA", r.status, metodo, caminho, "·", nome, passou ? "" : JSON.stringify(dados));
  return dados;
}

const perto = { latitude: 38.77801, longitude: -9.10201 }; // ~1 m do contentor 1
const longe = { latitude: 38.7790, longitude: -9.1020 }; // ~111 m do contentor 1

const sessao = async (email, pp) => (await pedir(`entrar ${email}`, "POST", "/auth/entrar", { corpo: { email, palavra_passe: pp }, esperado: 200 })).token;
const ana = await sessao("ana@heco.pt", "ana");
const op = await sessao("humayra@heco.pt", "humayra");
const admin = await sessao("tiago@heco.pt", "tiago");
const gestor = await sessao("margarida@heco.pt", "margarida");

await pedir("palavra-passe incorrecta recusada", "POST", "/auth/entrar", { corpo: { email: "ana@heco.pt", palavra_passe: "errada" }, esperado: 401 });
const nova = (await pedir("registo de cidadão", "POST", "/auth/registo", { corpo: { nome: "Rita Matos", email: "rita@heco.test", palavra_passe: "Teste123!" }, esperado: 201 })).token;

// Bugs corrigidos
await pedir("lista de utilizadores exige sessão", "GET", "/utilizadores", { esperado: 401 });
await pedir("cidadão não lista utilizadores", "GET", "/utilizadores", { token: ana, esperado: 403 });
await pedir("gestor lista utilizadores", "GET", "/utilizadores", { token: gestor, esperado: 200 });
await pedir("cidadão vê os próprios dados", "GET", "/utilizadores/4", { token: ana, esperado: 200 });
await pedir("cidadão não vê dados de outro", "GET", "/utilizadores/1", { token: ana, esperado: 403 });
await pedir("ocorrências exigem sessão", "GET", "/ocorrencias", { esperado: 401 });
await pedir("estado de validação inválido no filtro: 400", "GET", "/ocorrencias?estado_validacao=xpto", { token: op, esperado: 400 });
await pedir("contentor fora do município recusado", "POST", "/contentores", { token: admin, corpo: { municipio_id: 1, tipo: "Vidro", estado_atual: "vazio", latitude: 38.75, longitude: -9.102 }, esperado: 400 });
const vidro = await pedir("contentor dentro do município criado com código", "POST", "/contentores", { token: admin, corpo: { municipio_id: 1, tipo: "Vidro", estado_atual: "vazio", latitude: 38.779, longitude: -9.102 }, esperado: 201 });

// QR, filtro e previsão
await pedir("procurar contentor pelo código do QR", "GET", "/contentores/codigo/HECO-0001", { esperado: 200 });
await pedir("código inexistente", "GET", "/contentores/codigo/HECO-9999", { esperado: 404 });
await pedir("filtro por tipo", "GET", "/municipios/1/contentores?tipo=Embalagens", { esperado: 200 });
await pedir("tipos do município", "GET", "/municipios/1/tipos", { esperado: 200 });
await pedir("previsão de enchimento (6 ciclos de teste)", "GET", "/contentores/1/previsao", { esperado: 200 });
await pedir("previsão sem ciclos suficientes", "GET", `/contentores/${vidro.id}/previsao`, { esperado: 200 });

// Reporte com foto, GPS e regras antifraude
await pedir("reporte sem fotografia recusado", "POST", "/ocorrencias", { token: nova, form: { contentor_id: 1, estado_reportado: "cheio", ...perto }, esperado: 400 });
await pedir("reporte «vazio» recusado", "POST", "/ocorrencias", { token: nova, form: { contentor_id: 1, estado_reportado: "vazio", ...perto, foto: 1 }, esperado: 400 });
await pedir("reporte a mais de 50 m recusado", "POST", "/ocorrencias", { token: nova, form: { contentor_id: 1, estado_reportado: "cheio", ...longe, foto: 1 }, esperado: 422 });
await pedir("fotografia antiga recusada", "POST", "/ocorrencias", { token: nova, form: { contentor_id: 1, estado_reportado: "cheio", ...perto, foto: 1, foto_capturada_em: new Date(Date.now() - 3 * 3600000).toISOString() }, esperado: 422 });
const oc = await pedir("reporte válido com foto e GPS", "POST", "/ocorrencias", { token: nova, form: { contentor_id: 1, estado_reportado: "cheio", ...perto, foto: 1, descricao: "Sacos no chão." }, esperado: 201 });
await pedir("segundo reporte em menos de 30 min recusado", "POST", "/ocorrencias", { token: nova, form: { contentor_id: 1, estado_reportado: "cheio", ...perto, foto: 1 }, esperado: 429 });
await pedir("reporte igual pendente de outro cidadão recusado", "POST", "/ocorrencias", { token: ana, form: { contentor_id: 1, estado_reportado: "cheio", ...perto, foto: 1 }, esperado: 409 });
await pedir("autor vê a fotografia", "GET", `/ocorrencias/${oc.id}/foto`, { token: nova, esperado: 200 });
await pedir("outro cidadão não vê a ocorrência", "GET", `/ocorrencias/${oc.id}`, { token: ana, esperado: 404 });
await pedir("cidadão só lista as suas", "GET", "/ocorrencias?utilizador_id=4", { token: nova, esperado: 200 });
await pedir("equipa vê notificação do reporte", "GET", "/notificacoes", { token: op, esperado: 200 });

// Validação e recolha
await pedir("validação com estado inválido: 400", "PATCH", `/ocorrencias/${oc.id}/estado`, { token: op, corpo: { estado_validacao: "talvez" }, esperado: 400 });
await pedir("cidadão não valida", "PATCH", `/ocorrencias/${oc.id}/estado`, { token: nova, corpo: { estado_validacao: "aprovada" }, esperado: 403 });
await pedir("operador aprova", "PATCH", `/ocorrencias/${oc.id}/estado`, { token: op, corpo: { estado_validacao: "aprovada" }, esperado: 200 });
await pedir("contentor passou a cheio", "GET", "/contentores/1", { esperado: 200 });
await pedir("previsão de contentor cheio", "GET", "/contentores/1/previsao", { esperado: 200 });
await pedir("cidadão recebe notificação da aprovação", "GET", "/notificacoes", { token: nova, esperado: 200 });
await pedir("operador regista recolha", "PATCH", "/contentores/1/estado", { token: op, corpo: { estado: "vazio" }, esperado: 200 });
await pedir("indicadores para a equipa", "GET", "/indicadores?dias=30", { token: gestor, esperado: 200 });
await pedir("cidadão não vê indicadores", "GET", "/indicadores", { token: nova, esperado: 403 });

// Eliminação de conta
await pedir("operador não elimina a conta pela app", "DELETE", "/auth/eu", { token: op, esperado: 403 });
await pedir("cidadão elimina a conta", "DELETE", "/auth/eu", { token: nova, esperado: 204 });
await pedir("conta eliminada já não entra", "POST", "/auth/entrar", { corpo: { email: "rita@heco.test", palavra_passe: "Teste123!" }, esperado: 401 });
await pedir("sessão antiga deixa de valer", "GET", "/auth/eu", { token: nova, esperado: 401 });

console.log(`\n${ok}/${log.length} pedidos com o resultado esperado.`);
writeFileSync(process.env.SAIDA || "resultado-testes-api.json", JSON.stringify(log, null, 1));
process.exit(ok === log.length ? 0 : 1);
