import { perfilHorario, PERFIL_CONSTANTE, estimarK, prever } from './modelo.js';
import { erroMedioAbsoluto } from './estatistica.js';

export function avaliar(dados) {
    const treino = dados.map((d) => d.ciclos.slice(0, -1).filter((c) => c.estavaCheio));
    const perfil = perfilHorario(treino.flat().map((c) => c.reporteCheio));
    const linhas = [];
    dados.forEach((d, i) => {
        if (treino[i].length < 4) return; 
        const teste = d.ciclos.at(-1);
        const pm = prever(perfil, estimarK(treino[i], perfil).k, teste.inicio, teste.inicio);
        const pb = prever(PERFIL_CONSTANTE, estimarK(treino[i], PERFIL_CONSTANTE).k, teste.inicio, teste.inicio);
        if (pm.estado !== 'previsto' || pb.estado !== 'previsto') return;
        linhas.push({ id: d.id, observado: teste.reporteCheio, modelo: pm.t, baseline: pb.t });
    });
    const obs = linhas.map((l) => l.observado);
    return {
        perfil,
        linhas,
        maeModelo: erroMedioAbsoluto(linhas.map((l) => l.modelo), obs),
        maeBaseline: erroMedioAbsoluto(linhas.map((l) => l.baseline), obs),
    };
}
