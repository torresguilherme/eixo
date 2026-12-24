#!/usr/bin/env node
// Atualiza README e site com a versão que está em produção.
//
//   node script/publico/sincronizar.mjs            lê a versão em app.eixocrm.cv/api
//   node script/publico/sincronizar.mjs --mostrar  só imprime a versão em produção
//
// Só muda arquivos; quem envia é o workflow "Informações públicas" (README) e o
// deploy/encerrar-publicacao.sh (site). Rodar de novo sem versão nova não muda nada.
import { writeFileSync } from 'node:fs';
import { join } from 'node:path';
import {
  APP,
  GITHUB,
  RAIZ,
  SITE,
  compara,
  dataBr,
  ehBeta,
  html,
  ler,
  linkDaVersao,
  notasDe,
  releaseDe,
  resumoDe,
  secoesDoChangelog,
  trocaBloco,
  versaoEmProducao,
  versaoEstavel,
} from './publico.mjs';

const selo = (rotulo, valor, cor, link) => {
  const codifica = texto => encodeURIComponent(texto.replaceAll('-', '--'));
  const imagem = `https://img.shields.io/badge/${codifica(rotulo)}-${codifica(valor)}-${cor}`;
  return `[![${rotulo}: ${valor}](${imagem})](${link})`;
};

export function selos(versao, estavel) {
  return [
    selo(ehBeta(versao) ? 'beta atual' : 'versão', versao, 'B4691F', linkDaVersao(versao)),
    ...(estavel && estavel !== versao
      ? [selo('estável', estavel, '172A3B', linkDaVersao(estavel))]
      : []),
    selo('licença', 'MIT', '172A3B', './LICENSE'),
    selo('site', 'eixocrm.cv', '172A3B', SITE),
  ].join('\n');
}

export function tabelaDeVersoes(atual, estavel) {
  const imagem = versao => `\`ghcr.io/torresguilherme/eixo:${versao}\``;
  const linhas = [
    '| | Versão | Imagem Docker |',
    '|---|---|---|',
    `| **${ehBeta(atual.versao) ? 'Beta atual' : 'Versão atual'}**, no ar desde ${dataBr(atual.data)} | [${atual.versao}](${linkDaVersao(atual.versao)}) | ${imagem(atual.versao)} |`,
  ];
  if (estavel && estavel !== atual.versao) {
    linhas.push(`| **Última estável** | [${estavel}](${linkDaVersao(estavel)}) | ${imagem(estavel)} |`);
  }
  return linhas.join('\n');
}

export function linhaDoSite(atual) {
  const beta = ehBeta(atual.versao)
    ? ' <span data-i18n="versao.beta">(beta, para pilotos)</span>'
    : '';
  return `            <span data-i18n="versao.atual">Versão atual:</span> <a href="${linkDaVersao(atual.versao)}" target="_blank" rel="noopener">${atual.versao}</a>${beta}`;
}

export function dadosEstruturados(atual) {
  const dados = {
    '@context': 'https://schema.org',
    '@type': 'SoftwareApplication',
    name: 'EIXO',
    applicationCategory: 'BusinessApplication',
    operatingSystem: 'Linux, Docker',
    softwareVersion: atual.versao,
    datePublished: atual.data,
    url: `${SITE}/`,
    downloadUrl: GITHUB,
    releaseNotes: `${SITE}/novidades/`,
    license: `${GITHUB}/blob/main/LICENSE`,
    inLanguage: 'pt-BR',
    offers: { '@type': 'Offer', price: '0', priceCurrency: 'BRL' },
  };
  return `  <script type="application/ld+json">${JSON.stringify(dados)}</script>`;
}

export function novidades(secoes) {
  return secoes
    .map((secao, indice) => {
      const notas = notasDe(secao);
      return `      <details class="ex-nova" id="v${secao.versao}"${indice ? '' : ' open'}>
        <summary>
          <span class="ex-nova-titulo"><b>${secao.versao}</b> <time datetime="${secao.data}">${dataBr(secao.data)}</time></span>
          <span class="ex-nova-resumo">${resumoDe(secao.versao, notas)}</span>
        </summary>
        <div class="ex-nova-corpo">
${html(notas)}
<p><a href="${linkDaVersao(secao.versao)}">Ver a versão ${secao.versao} no GitHub</a></p>
        </div>
      </details>`;
    })
    .join('\n');
}

export async function sincronizar() {
  const versao = await versaoEmProducao();
  const [, estavel] = await Promise.all([releaseDe(versao), versaoEstavel()]);
  const secoes = secoesDoChangelog(ler('CHANGELOG.md'));
  const atual = secoes.find(secao => secao.versao === versao);
  if (!atual) throw new Error(`O CHANGELOG não tem a seção da versão ${versao}.`);
  // Nada que veio depois da versão no ar aparece: pode ser candidata ou rollback.
  const publicadas = secoes.filter(
    secao => compara(secao.versao, versao) <= 0 && compara(secao.versao, '0.8.0-beta.1') >= 0
  );

  const grava = (caminho, texto) => {
    if (ler(caminho) === texto) return;
    writeFileSync(join(RAIZ, caminho), texto);
    console.log(`atualizado: ${caminho}`);
  };
  const troca = (caminho, blocos) =>
    grava(
      caminho,
      Object.entries(blocos).reduce(
        (texto, [nome, conteudo]) => trocaBloco(texto, nome, conteudo),
        ler(caminho)
      )
    );

  troca('README.md', {
    selos: selos(versao, estavel),
    versao: tabelaDeVersoes(atual, estavel),
  });
  troca('public/landing/index.html', {
    versao: linhaDoSite(atual),
    dados: dadosEstruturados(atual),
  });
  troca('public/landing/novidades/index.html', { novidades: novidades(publicadas) });
  grava(
    'public/landing/versao.json',
    `${JSON.stringify(
      {
        producao: versao,
        publicada_em: atual.data,
        beta: ehBeta(versao),
        estavel,
        notas: linkDaVersao(versao),
      },
      null,
      2
    )}\n`
  );
  console.log(`Em produção: ${versao}. Última estável: ${estavel}. Fonte: ${APP}/api`);
}

if (process.argv[1]?.endsWith('sincronizar.mjs')) {
  const tarefa = process.argv.includes('--mostrar')
    ? versaoEmProducao().then(versao => console.log(versao))
    : sincronizar();
  tarefa.catch(erro => {
    console.error(`Nada foi atualizado. ${erro.message}`);
    process.exit(1);
  });
}
