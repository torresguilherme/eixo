import assert from 'node:assert/strict';
import { afterEach, beforeEach, test } from 'node:test';
import {
  compara,
  html,
  releaseDe,
  resumo,
  secoesDoChangelog,
  trocaBloco,
  versaoEmProducao,
  versaoEstavel,
} from './publico.mjs';
import { linhaDoSite, novidades, selos, tabelaDeVersoes } from './sincronizar.mjs';
import { linksDe } from './conferir.mjs';

const original = globalThis.fetch;
const responde = (corpo, status = 200) => {
  globalThis.fetch = async () => new Response(JSON.stringify(corpo), { status });
};
beforeEach(() => {
  process.env.GITHUB_TOKEN = 'teste';
});
afterEach(() => {
  globalThis.fetch = original;
});

test('a versão pública é a que está rodando', async () => {
  responde({ version: '1.2.0-beta.3', queue_services: 'ok', data_services: 'ok' });
  assert.equal(await versaoEmProducao(), '1.2.0-beta.3');
});

test('produção com problema ou resposta estranha não vira versão pública', async () => {
  responde({ version: '1.2.0', queue_services: 'failing', data_services: 'ok' });
  await assert.rejects(versaoEmProducao(), /saudável/);
  responde({ version: '1.2.0"><script>', queue_services: 'ok', data_services: 'ok' });
  await assert.rejects(versaoEmProducao(), /inesperada/);
});

test('release ausente, rascunho ou mal classificada interrompe', async () => {
  responde({}, 404);
  await assert.rejects(releaseDe('1.0.0'), /sem release/);
  responde({ draft: true, prerelease: false });
  await assert.rejects(releaseDe('1.0.0'), /rascunho/);
  responde({ draft: false, prerelease: false });
  await assert.rejects(releaseDe('1.0.0-beta.1'), /classificada errado/);
  responde({ tag_name: 'v1.0.0-beta.1' });
  await assert.rejects(versaoEstavel(), /como estável/);
});

test('ordena versões com beta antes da final', () => {
  const lista = ['0.8.0', '0.8.0-beta.10', '0.7.3', '0.8.0-beta.9'];
  assert.deepEqual(lista.sort(compara), ['0.7.3', '0.8.0-beta.9', '0.8.0-beta.10', '0.8.0']);
});

test('ignora o que ainda não foi lançado', () => {
  const texto = '# C\n\n## [Não lançado]\n\nsegredo\n\n## [1.0.0] — 2027-01-02\n\nPronto.\n';
  assert.deepEqual(secoesDoChangelog(texto), [
    { versao: '1.0.0', data: '2027-01-02', corpo: 'Pronto.' },
  ]);
});

test('escreve HTML seguro a partir das notas', () => {
  const saida = html('### Novo\n\n- **Um** <b>\n  segue [doc](docs/A.md)\n- [x](javascript:alert)\n\nFim `a<b`.');
  assert.equal(
    saida,
    '<h3>Novo</h3>\n<ul>\n<li><strong>Um</strong> &lt;b&gt; segue <a href="https://github.com/torresguilherme/eixo/blob/main/docs/A.md">doc</a></li>\n<li>x</li>\n</ul>\n<p>Fim <code>a&lt;b</code>.</p>'
  );
  assert.equal(
    html('![Tela "nova"](https://a.b/t.webp) ![x](javascript:alert)'),
    '<p><img src="https://a.b/t.webp" alt="Tela &quot;nova&quot;" loading="lazy"> !x</p>'
  );
  assert.equal(resumo('### T\n\nPrimeira [frase](x). Segunda.'), 'Primeira frase.');
});

test('só mexe dentro do bloco marcado', () => {
  const texto = 'a\n<!-- v:inicio (x) -->\nvelho\n<!-- v:fim -->\nb';
  assert.equal(trocaBloco(texto, 'v', '$1 novo'), 'a\n<!-- v:inicio (x) -->\n$1 novo\n<!-- v:fim -->\nb');
  assert.throws(() => trocaBloco('nada', 'v', ''), /Não achei/);
});

test('beta nunca é apresentada como estável', () => {
  const beta = { versao: '1.1.0-beta.2', data: '2027-02-03', corpo: 'Oi.' };
  assert.match(selos(beta.versao, '1.0.0'), /beta%20atual-1\.1\.0--beta\.2/);
  assert.match(tabelaDeVersoes(beta, '1.0.0'), /Beta atual[\s\S]*03\/02\/2027[\s\S]*Última estável[\s\S]*1\.0\.0/);
  assert.match(linhaDoSite(beta), /beta, para pilotos/);
  const final = { ...beta, versao: '1.1.0' };
  assert.doesNotMatch(linhaDoSite(final) + tabelaDeVersoes(final, '1.1.0'), /[Bb]eta|Última estável/);
  assert.match(novidades([beta, final]), /id="v1\.1\.0-beta\.2" open>[\s\S]*id="v1\.1\.0">/);
});

test('confere links de HTML e Markdown, menos âncoras e LinkedIn', () => {
  const texto = '<a href="/a/#b"> <a href="#c"> <a href="https://www.linkedin.com/in/x"> [r](./docs/R.md)';
  assert.deepEqual(linksDe(texto, 'https://x.test/'), ['https://x.test/a/', 'https://x.test/docs/R.md']);
});
