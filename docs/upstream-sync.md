# Acompanhamento do Chatwoot original (upstream)

O EIXO é um fork do Chatwoot. Manter o fork saudável depende de uma regra clara
sobre **quando**, **como** e **o que** trazer do projeto original. Este documento
define essa política.

## Baseline

O fork parte do Chatwoot **4.20.2** (`VERSION_CW`). Todo código herdado do
original continua sujeito às atualizações do upstream; o que é da EIXO vive em
arquivos e módulos próprios (veja a seção "Propriedade do código").

## Ritmo

- **Trimestral**, alinhado às releases estáveis do Chatwoot. Não perseguimos
  cada commit do upstream.
- Fora do ciclo ficam apenas as atualizações de **segurança** (veja abaixo),
  que entram assim que estiverem disponíveis, num PR próprio.

## Como funciona um ciclo de sincronização

1. **Preparar o remoto.** Adicione o Chatwoot como remoto de leitura, uma vez:
   ```bash
   git remote add upstream https://github.com/chatwoot/chatwoot.git
   git fetch upstream --tags
   ```
2. **Escolher o alvo.** Selecione a tag estável de destino (ex.: `v4.21.0`) e
   crie uma branch `chore/upstream-4.21` a partir de `main`.
3. **Trazer a mudança**, não o merge cego:
   ```bash
   git merge v4.21.0   # ou um range específico, ex.: v4.20.2..v4.21.0
   ```
   Resolva os conflitos olhando caso a caso. Conflitos recorrentes indicam que
   a EIXO alterou demais um arquivo do upstream — trate isso como dívida (veja
   "Propriedade do código").
4. **Respeitar o licenciamento.** O Chatwoot tem licença MIT na parte aberta e
   uma licença diferente na Enterprise. Ao remover `enterprise/` da árvore
   pública do EIXO, confirme que nenhum arquivo removido era código de terceiros
   (proprietário) que não pode ser redistribuído. Na dúvida, não remova.
5. **Ler antes de aceitar.** Leia as release notes, changelogs e guias de
   migração da faixa inteira de versões (não só entre duas tags). Confirme
   compatibilidade de Ruby, Rails, Node e dependências conforme `AGENTS.md`
   (Dependencies).
6. **Rodar os dois portões.** A suíte de backend roda nas edições `community`
   (sem `enterprise/`) e `full` (com `enterprise/`). Rode as duas antes do
   merge, além do E2E do fluxo principal da secretária.
7. **PR próprio.** A sincronização acompanha o processo de um-PR-por-assunto
   (veja [`CONTRIBUTING.md`](CONTRIBUTING.md)). O PR descreve o range trazido,
   os conflitos resolvidos e o que foi deliberadamente deixado de fora.

## O que aceitamos do upstream

- Correções de bug e de segurança em código herdado.
- Melhorias de infraestrutura, build, deploy e dependências compatíveis com as
  extensões da EIXO.
- Recursos novos do núcleo que não conflitem com o escopo declarado em
  `PRODUCT.md` (ex.: canais ou produtos fora de escopo entram como código
  inerte, sem virar promessa de suporte).

## O que recusamos

- Recursos que dependem de terceiros fora do escopo (Meta Cloud API, Instagram,
  chamadas via Meta), conforme `PRODUCT.md`.
- Mudanças que reintroduzam a marca original na interface.
- Qualquer coisa que exija reescrever os módulos da EIXO de forma acoplada;
  nesse caso, adapte via extensão, não substituindo o upstream.

## Propriedade do código

Para reduzir o custo de cada ciclo, prefira sempre **estender** o upstream
(módulos, hooks, flags, `prepend_mod_with` / `include_mod_with`) em vez de
**editar** arquivos herdados. Os módulos da EIXO (CRM, catálogo, rastreamento,
propostas, Pix, financeiro, calendário, consultas) vivem no núcleo, em arquivos
próprios, e não devem modificar arquivos do Chatwoot mais do que o necessário
para se registrar.

## Segurança fora de ciclo

Vulnerabilidades no upstream seguem o processo de [`SECURITY.md`](SECURITY.md).
Ao aplicar um patch de segurança do Chatwoot, abra um PR isolado
(`fix(seguranca): ...`) com a regressão que cobre o caminho afetado, sem esperar
o ciclo trimestral.
