// Peças usadas por sincronizar.mjs e conferir.mjs. Sem dependências: roda só com o Node.
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

export const RAIZ = join(fileURLToPath(import.meta.url), '..', '..', '..');
export const REPO = 'torresguilherme/eixo';
export const GITHUB = `https://github.com/${REPO}`;
export const SITE = process.env.EIXO_SITE_URL || 'https://eixocrm.cv';
export const APP = process.env.EIXO_APP_URL || 'https://app.eixocrm.cv';

const VERSAO = /^\d+\.\d+\.\d+(-[a-z]+\.\d+)?$/;

export const ehBeta = versao => versao.includes('-');
export const linkDaVersao = versao => `${GITHUB}/releases/tag/v${versao}`;
export const dataBr = iso => iso.split('-').reverse().join('/');
export const ler = caminho =>
  readFileSync(join(RAIZ, caminho), 'utf8').replaceAll('\r\n', '\n');

export async function buscar(url, opcoes = {}) {
  let erro;
  for (let vez = 0; vez < 3; vez += 1) {
    try {
      // eslint-disable-next-line no-await-in-loop
      const resposta = await fetch(url, {
        ...opcoes,
        signal: AbortSignal.timeout(15000),
      });
      if (resposta.status < 500 && resposta.status !== 429) return resposta;
      erro = new Error(`${url} respondeu ${resposta.status}`);
    } catch (falha) {
      erro = falha;
    }
    // eslint-disable-next-line no-await-in-loop
    await new Promise(pronto => {
      setTimeout(pronto, 2000 * (vez + 1));
    });
  }
  throw erro;
}

// Sem acesso, o GitHub limita a 60 consultas por hora. No computador de quem
// publica, usa o acesso que o gh já tem; ele nunca é impresso.
let acesso;
function tokenDoGithub() {
  acesso ??= process.env.GITHUB_TOKEN || process.env.GH_TOKEN;
  if (acesso === undefined) {
    try {
      acesso = execFileSync('gh', ['auth', 'token'], {
        encoding: 'utf8',
        stdio: ['ignore', 'pipe', 'ignore'],
      }).trim();
    } catch {
      acesso = '';
    }
  }
  return acesso;
}

export function api(caminho) {
  const token = tokenDoGithub();
  return buscar(`https://api.github.com/repos/${REPO}/${caminho}`, {
    headers: {
      accept: 'application/vnd.github+json',
      ...(token ? { authorization: `Bearer ${token}` } : {}),
    },
  });
}

// A versão pública é a que a aplicação em produção diz estar rodando. Uma tag
// nova, um deploy que falhou ou um rollback não mudam isso por conta própria.
export async function versaoEmProducao() {
  const resposta = await buscar(`${APP}/api`);
  if (!resposta.ok) throw new Error(`${APP}/api respondeu ${resposta.status}`);
  const estado = await resposta.json();
  if (!VERSAO.test(estado.version || '')) {
    throw new Error(`Versão inesperada em ${APP}/api: ${estado.version}`);
  }
  if (estado.queue_services !== 'ok' || estado.data_services !== 'ok') {
    throw new Error('A aplicação em produção não está saudável.');
  }
  return estado.version;
}

export async function releaseDe(versao) {
  const resposta = await api(`releases/tags/v${versao}`);
  if (resposta.status === 404) {
    throw new Error(`A versão ${versao} está no ar sem release no GitHub.`);
  }
  if (!resposta.ok) throw new Error(`O GitHub respondeu ${resposta.status}.`);
  const release = await resposta.json();
  if (release.draft) throw new Error(`A release ${versao} é um rascunho.`);
  if (release.prerelease !== ehBeta(versao)) {
    throw new Error(`A release ${versao} está classificada errado (beta/estável).`);
  }
  return release;
}

// "Latest" do GitHub: a última release que não é pré-release.
export async function versaoEstavel() {
  const resposta = await api('releases/latest');
  if (resposta.status === 404) return null;
  if (!resposta.ok) throw new Error(`O GitHub respondeu ${resposta.status}.`);
  const versao = (await resposta.json()).tag_name.replace(/^v/, '');
  if (ehBeta(versao)) {
    throw new Error(`O GitHub apresenta a beta ${versao} como estável.`);
  }
  return versao;
}

export function compara(a, b) {
  const partes = versao => {
    const [base, beta] = versao.split('-');
    const numero = beta ? Number(beta.split('.')[1]) : Infinity;
    return [...base.split('.').map(Number), numero];
  };
  const [x, y] = [partes(a), partes(b)];
  const i = x.findIndex((valor, indice) => valor !== y[indice]);
  return i < 0 ? 0 : Math.sign(x[i] - y[i]);
}

export function secoesDoChangelog(texto) {
  const pedacos = texto.split(/^## \[/m).slice(1);
  return pedacos.flatMap(pedaco => {
    const titulo = pedaco.match(/^([^\]]+)\] — (\d{4}-\d{2}-\d{2})\n/);
    if (!titulo || !VERSAO.test(titulo[1])) return [];
    const corpo = pedaco.slice(titulo[0].length).trim();
    return [{ versao: titulo[1], data: titulo[2], corpo }];
  });
}

// Notas oficiais: o texto da release quando existe, senão o CHANGELOG.
export function notasDe(secao) {
  const arquivo = `docs/release-notes/v${secao.versao}.md`;
  return existsSync(join(RAIZ, arquivo)) ? ler(arquivo).trim() : secao.corpo;
}

const escapa = texto =>
  texto
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

function endereco(alvo) {
  if (/^https:\/\//.test(alvo)) return alvo;
  if (/^(#|[a-z]+:)/i.test(alvo)) return null;
  return `${GITHUB}/blob/main/${alvo.replace(/^\.?\//, '')}`;
}

function linha(texto) {
  const codigos = [];
  return escapa(texto)
    .replace(/`([^`]+)`/g, (_, codigo) => `\u0000${codigos.push(codigo) - 1}\u0000`)
    .replace(/!\[([^\]]*)\]\((https:[^)\s]+)\)/g, '<img src="$2" alt="$1" loading="lazy">')
    .replace(/\[([^\]]+)\]\(([^)\s]+)\)/g, (_, rotulo, alvo) => {
      const url = endereco(alvo);
      return url ? `<a href="${url}">${rotulo}</a>` : rotulo;
    })
    .replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>')
    .split('\u0000')
    .map((parte, i) => (i % 2 ? `<code>${codigos[Number(parte)]}</code>` : parte))
    .join('');
}

// O bastante do Markdown das nossas notas: títulos, parágrafos, listas e imagens.
export function html(markdown) {
  const saida = [];
  let lista = null;
  let bloco = [];
  const fecha = () => {
    if (bloco.length) {
      const texto = linha(bloco.join(' '));
      saida.push(lista ? `<li>${texto}</li>` : `<p>${texto}</p>`);
    }
    bloco = [];
  };
  const fechaLista = () => {
    fecha();
    if (lista) saida.push(`</${lista}>`);
    lista = null;
  };
  markdown.split('\n').forEach(crua => {
    const texto = crua.trim();
    const titulo = texto.match(/^#{2,4} (.+)$/);
    const item = texto.match(/^([-*]|\d+\.) (.+)$/);
    if (titulo) {
      fechaLista();
      saida.push(`<h3>${linha(titulo[1])}</h3>`);
    } else if (item) {
      const tipo = /\d/.test(item[1]) ? 'ol' : 'ul';
      if (lista === tipo) fecha();
      else {
        fechaLista();
        lista = tipo;
        saida.push(`<${tipo}>`);
      }
      bloco.push(item[2]);
    } else if (!texto) {
      fecha();
    } else {
      if (lista && !bloco.length) fechaLista();
      bloco.push(texto);
    }
  });
  fechaLista();
  return saida.join('\n');
}

// Frase de cada versão: a do arquivo de resumos, senão a primeira das notas.
export function resumoDe(versao, notas) {
  const frases = JSON.parse(ler('docs/release-notes/resumos.json'));
  return frases[versao] ? escapa(frases[versao]) : resumo(notas);
}

export function resumo(markdown) {
  const paragrafo = markdown
    .split(/\n\s*\n/)
    .find(parte => !/^(#|[-*] |\d+\. )/.test(parte.trim()));
  if (!paragrafo) return '';
  const texto = paragrafo
    .replace(/\s+/g, ' ')
    .replace(/\[([^\]]+)\]\([^)]+\)/g, '$1')
    .replace(/[*`]/g, '')
    .trim();
  return escapa(texto.match(/^.*?[.:](?=\s|$)/)?.[0].replace(/:$/, '.') || texto);
}

export function trocaBloco(texto, nome, conteudo) {
  const marcas = new RegExp(
    `([ \\t]*<!-- ${nome}:inicio[^>]*-->\\n)[\\s\\S]*?([ \\t]*<!-- ${nome}:fim -->)`
  );
  if (!marcas.test(texto)) throw new Error(`Não achei o bloco "${nome}".`);
  return texto.replace(marcas, (_, inicio, fim) => `${inicio}${conteudo}\n${fim}`);
}
