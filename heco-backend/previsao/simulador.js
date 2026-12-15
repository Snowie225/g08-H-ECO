
export function gerador(semente) {
    let a = semente >>> 0;
    const u = () => { 
        a = (a + 0x6D2B79F5) >>> 0;
        let t = a;
        t = Math.imul(t ^ (t >>> 15), t | 1);
        t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
    const normal = () => Math.sqrt(-2 * Math.log(1 - u())) * Math.cos(2 * Math.PI * u());
    const exponencial = (m) => -m * Math.log(1 - u());
    return { u, normal, exponencial };
}

const BRUTO = [0.3, 0.2, 0.2, 0.2, 0.2, 0.3, 0.6, 1.2, 1.6, 1.4, 1.0, 1.0,
               1.2, 1.2, 1.0, 0.9, 1.0, 1.2, 1.5, 1.9, 2.0, 1.7, 1.1, 0.6];
const M = BRUTO.reduce((s, v) => s + v, 0) / 24;
export const PERFIL_REAL = BRUTO.map((v) => v / M);
export const PERFIL_PLANO = Array(24).fill(1);

function taxa(perfil, t) {
    const h = ((t % 24) + 24) % 24, i = Math.floor(h), f = h - i;
    return perfil[i] * (1 - f) + perfil[(i + 1) % 24] * f;
}

function instanteCheio(perfil, k, inicio) {
    let t = inicio, nivel = 0;
    const dt = 1 / 60;
    while (nivel < 1) { nivel += k * dt * (taxa(perfil, t) + taxa(perfil, t + dt)) / 2; t += dt; }
    return t;
}

export function simular({ contentores = 30, ciclos = 12, semente = 1, perfil = PERFIL_REAL } = {}) {
    const g = gerador(semente);
    const dados = [];
    for (let c = 0; c < contentores; c++) {
        const duracaoMedia = 24 + g.u() * 72; 
        const kBase = 1 / duracaoMedia;
        let inicio = g.u() * 24;
        const lista = [];
        for (let i = 0; i < ciclos; i++) {
            const k = kBase * Math.exp(0.15 * g.normal()); 
            const cheio = instanteCheio(perfil, k, inicio);
            let reporte = cheio + g.exponencial(1.5); 
            const h = ((reporte % 24) + 24) % 24;
            if (h < 7) reporte += 7 - h + g.u() * 2; 
            const recolha = reporte + 3 + g.u() * 9; 
            lista.push({ inicio, cheioReal: cheio, reporteCheio: reporte, recolha, estavaCheio: true });
            inicio = recolha;
        }
        dados.push({ id: c + 1, ciclos: lista });
    }
    return dados;
}
