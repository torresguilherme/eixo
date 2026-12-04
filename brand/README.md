# Marca EIXO

**Todas as conexões passam por aqui.**

Este diretório reúne os ativos de marca do EIXO (logotipo, telas de produto e o filme de lançamento). Os ativos usados pelo aplicativo em si ficam em [`../public/brand-assets`](../public/brand-assets) e [`../public`](../public).

## Paleta

| Cor | Hex | Uso |
| --- | --- | --- |
| Navy | `#172A3B` | Fundo da marca, texto principal |
| Laranja | `#F2A65A` | Destaque, traço "eixo" |
| Areia | `#E9E5DC` | Traço claro, texto sobre navy |
| Tinta | `#0A121B` | Fundo escuro |
| Vermelho | `#E5484D` | Badge de notificação |

## Símbolo

O símbolo é um **feixe de linhas curvas** que converge para um eixo central,
representando as conexões que chegam de todos os lados e se encontram em um só
lugar. O logotipo oficial (símbolo + palavra **EIXO**) fica em
[`../logo`](../logo) e as versões usadas pelo aplicativo em
[`../public/brand-assets`](../public/brand-assets).

## Arquivos

- `EIXO-filme-lancamento-9x16.mp4` — filme de lançamento (9:16, 20s).
- `EIXO-filme-animatico.html` — animático do filme (abre no navegador).
- `EIXO-filme-lancamento-storyboard.md` — storyboard e roteiro de produção.
- `EIXO-frame-*.png` — frames-chave do filme.
- `brand-*.png` — telas do produto.
- `animatic-*.png` — frames intermediários do animático.

## Pendências

- **Re-renderizar o MP4 e os frames-chave** com o símbolo atual (o feixe): o
  animático HTML já usa o símbolo oficial, mas `EIXO-filme-lancamento-9x16.mp4`
  e `EIXO-frame-3-convergencia-X.png` ainda são do símbolo "X" provisório. Requer
  um encoder (ffmpeg) e a trilha/locução finais.
