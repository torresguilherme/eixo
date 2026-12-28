#!/usr/bin/env node
// Confere se produção, GitHub e site contam a mesma história, e se os links abrem.
//
//   node script/publico/conferir.mjs
//
// Só lê. Sai com erro e lista as diferenças se algo estiver desatualizado.
import {
  APP,
  REPO,
  SITE,
  api,
  buscar,
  ehBeta,
  linkDaVersao,
  releaseDe,
  versaoEmProducao,
  versaoEstavel,
} from './publico.mjs';

const problemas = [];
const confere = (certo, texto) => {
  console.log(`${certo ? 'ok  ' : 'ERRO'} ${texto}`);
  if (!certo) problemas.push(texto);
};
const pagina = async caminho => {
  const resposta = await buscar(`${SITE}${caminho}`, { cache: 'no-store' });
  return resposta.ok ? resposta.text() : '';
};

async function imagemNoRegistro(versao) {
  const acesso = await buscar(`https://ghcr.io/token?scope=repository:${REPO}:pull`);
  const { token } = await acesso.json();
  const resposta = await buscar(`https://ghcr.io/v2/${REPO}/manifests/${versao}`, {
    headers: {
      authorization: `Bearer ${token}`,
      accept: 'application/vnd.oci.image.index.v1+json',
    },
  });
  return resposta.ok;
}

// O LinkedIn recusa robôs; os demais precisam abrir.
export function linksDe(texto, base) {
  const achados = [
    ...texto.matchAll(/(?:href|src)="([^"#][^"]*)"/g),
    ...texto.matchAll(/\]\(([^)\s#][^)\s]*)\)/g),
  ].map(achado => new URL(achado[1].replaceAll('&amp;', '&'), base));
  return achados
    .filter(url => url.protocol === 'https:' && !/linkedin\.com$/.test(url.hostname))
    .map(url => {
      url.hash = '';
      return url.href;
    });
}

async function abre(url) {
  try {
    const cabeca = await buscar(url, { method: 'HEAD' });
    if (cabeca.ok) return true;
    return (await buscar(url)).ok;
  } catch {
    return false;
  }
}

async function conferir(versaoEsperada) {
  const versao = await versaoEmProducao();
  if (versaoEsperada && versao !== versaoEsperada) {
    throw new Error(`A produção mudou de ${versaoEsperada} para ${versao}.`);
  }
  console.log(`Em produção (${APP}): ${versao}\n`);
  const [release, estavel, imagem, dados, inicio, novidades, leiame] = await Promise.all([
    releaseDe(versao).catch(erro => {
      confere(false, erro.message);
      return null;
    }),
    versaoEstavel().catch(erro => confere(false, erro.message)),
    imagemNoRegistro(versao),
    pagina('/versao.json').then(texto => (texto ? JSON.parse(texto) : {})),
    pagina('/'),
    pagina('/novidades/'),
    api('contents/README.md')
      .then(resposta => resposta.json())
      .then(arquivo => Buffer.from(arquivo.content, 'base64').toString()),
  ]);
  if (release) confere(true, 'GitHub: release publicada e classificada certo');
  confere(estavel !== undefined, `GitHub: "Latest" é uma versão estável (${estavel})`);
  confere(imagem, 'GitHub: imagem Docker disponível');
  confere(
    dados.producao === versao && dados.beta === ehBeta(versao) && dados.notas === linkDaVersao(versao),
    `Site: versao.json informa versão, classificação e notas coerentes (${dados.producao})`
  );
  confere(inicio.includes(`href="${linkDaVersao(versao)}"`), 'Site: página inicial aponta para a versão');
  confere(inicio.includes(`"softwareVersion":"${versao}"`), 'Site: metadados apontam para a versão');
  confere(novidades.includes(`id="v${versao}" open`), 'Site: novidades abre na versão');
  confere(leiame.includes(`| [${versao}](${linkDaVersao(versao)})`), 'README: mostra a versão');
  const selo = ehBeta(versao) ? 'beta atual' : 'versão';
  confere(leiame.includes(`![${selo}: ${versao}]`), 'README: selo mostra a versão');

  const links = new Set([
    ...linksDe(inicio, `${SITE}/`),
    ...linksDe(novidades, `${SITE}/novidades/`),
    ...linksDe(leiame, `https://github.com/${REPO}/blob/main/`),
    ...['boas-praticas-whatsapp', 'privacidade', 'termos', 'exclusao-de-dados', 'robots.txt', 'sitemap.xml'].map(
      nome => `${SITE}/${nome}${nome.includes('.') ? '' : '/'}`
    ),
  ]);
  const fila = [...links];
  const quebrados = [];
  await Promise.all(
    Array.from({ length: 8 }, async () => {
      while (fila.length) {
        const url = fila.shift();
        // eslint-disable-next-line no-await-in-loop
        if (!(await abre(url))) quebrados.push(url);
      }
    })
  );
  confere(!quebrados.length, `Links: ${links.size} conferidos${quebrados.map(url => `\n       ${url}`).join('')}`);
  if (versaoEsperada) {
    confere((await versaoEmProducao()) === versaoEsperada, 'Produção continua na versão que está sendo encerrada');
  }
  if (problemas.length) process.exit(1);
}

if (process.argv[1]?.endsWith('conferir.mjs')) {
  conferir(process.argv[2]).catch(erro => {
    console.error(`Não deu para conferir. ${erro.message}`);
    process.exit(1);
  });
}
