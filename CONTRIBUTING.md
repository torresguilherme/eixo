# Como contribuir com o EIXO

O EIXO é um fork do Chatwoot. Para o guia genérico do projeto original, veja o
[Contributing Guide](https://www.chatwoot.com/docs/contributing-guide). Este
arquivo descreve as regras **próprias do EIXO** que valem por cima daquele guia.

As regras de engenharia (validação no model, sem SQL cru, i18n, testes,
Conventional Commits, compatibilidade Enterprise) estão em [`AGENTS.md`](AGENTS.md).
Leia-as antes de abrir um PR.

## Um PR por assunto

Cada pull request resolve **um assunto**. "Assunto" aqui significa uma mudança
que um revisor consegue entender e reverter sozinha:

- uma funcionalidade nova;
- uma correção de bug (com a regressão que a cobre);
- uma mudança de infraestrutura ou deploy;
- uma refatoração sem mudança de comportamento.

Não misture esses tipos no mesmo PR. Um PR que troca arquitetura, mexe no deploy
e ainda adiciona funcionalidades é impossível de revisar bem e não pode ser
revertido em partes se algo quebrar em produção.

Na prática:

- Comece a branch a partir de `main` e mantenha-a curta. Se o branch já está
  aberto há dias, ele está grande demais.
- Divida a entrega em commits pequenos e descritivos, cada um passando nos
  testes por conta própria.
- Não deixe trabalho acumulado sem commit por várias rodadas. Commite cedo, no
  menor incremento que ainda conta uma história coerente.
- Se dependências entre PRs forem inevitáveis, use PRs empilhados (stacked) e
  diga na descrição qual PR precisa ser mergeado antes.

## Commits

Use Conventional Commits (`type(scope): subject`), com o assunto em pt-BR, como
o restante do repositório. Commite com o seu nome e e-mail reais — não use um
autor genérico do projeto, pois o histórico precisa mostrar quem fez o quê.

## Antes de pedir revisão

- Rode o linter e os testes do que mudou (`bundle exec rubocop`,
  `pnpm exec eslint`, os specs focados).
- Se a mudança é visível para o cliente (dashboard, widget, API, módulos),
  cubra o fluxo principal com o teste de ponta a ponta (veja
  [`tests/playwright/README.md`](tests/playwright/README.md)).
- Descreva no PR: o que muda para o usuário, como testar e o ticket associado.

## Atualizações do Chatwoot original (upstream)

O EIXO acompanha o upstream em um ritmo definido e documentado. Antes de mexer
em código herdado do Chatwoot, veja
[`docs/upstream-sync.md`](docs/upstream-sync.md) para entender como as
atualizações são trazidas e o que se aceita delas.
