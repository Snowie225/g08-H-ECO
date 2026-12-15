import { trapezios, nos, bissecao } from './numerico.js';
import { mediana, quantil } from './estatistica.js';

export const PERFIL_CONSTANTE = Array(24).fill(1); 

export function perfilHorario(horasReportes) {
    const contagem = Array(24).fill(1);
    for (const t of horasReportes) contagem[Math.floor(((t % 24) + 24) % 24)] += 1;
    const m = contagem.reduce((s, v) => s + v, 0) / 24;
    return contagem.map((v) => v / m);
}

export function w(perfil, tau) {
    const h = ((tau % 24) + 24) % 24;
    const i = Math.floor(h);
    const f = h - i;
    return perfil[i] * (1 - f) + perfil[(i + 1) % 24] * f;
}

export function integralW(perfil, s, t) {
    return trapezios((tau) => w(perfil, tau), nos(s, t, 0.25));
}

export function estimarK(ciclos, perfil) {
    const ks = ciclos.slice(-8).map((c) => 1 / integralW(perfil, c.inicio, c.reporteCheio));
    if (ks.length < 3) return null; 
    return { k: mediana(ks), q1: quantil(ks, 0.25), q3: quantil(ks, 0.75), ks };
}

export function prever(perfil, k, inicio, agora) {
    const F = (t) => k * integralW(perfil, inicio, t) - 1;
    if (F(agora) >= 0) return { estado: 'pode estar cheio' };
    const fim = agora + 14 * 24;
    if (F(fim) < 0) return { estado: 'sem previsão' };
    const r = bissecao(F, agora, fim, 5 / 60);
    return { estado: 'previsto', t: r.raiz, iteracoes: r.iteracoes, historico: r.historico };
}
