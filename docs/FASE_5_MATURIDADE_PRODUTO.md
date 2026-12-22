# Fase 5 — maturidade do produto

Objetivo: preparar o EIXO para receber usuários reais, consolidando o que
já existe, sem reconstruir o CRM nem adicionar funcionalidades grandes.
Recortes: F5.1 primeiro acesso, F5.2 experiência operacional, F5.3
desempenho, F5.4 segurança e confiabilidade, F5.5 acessibilidade e
experiência móvel, F5.6 operação e documentação, F5.7 homologação da
beta.20. A beta.20 só será publicada com autorização.

## Estado

- Produção: 0.8.0-beta.19, revisão `5bb0b02459`, desde 22/12/2026.
  Detalhes em [BETA_19_PUBLICACAO_CONTROLADA.md](BETA_19_PUBLICACAO_CONTROLADA.md).
  O Agente de IA continua pausado.
- Branch `feat/maturidade-produto-f5`, worktree `tmp/fase5-worktree`,
  criada a partir do `main` publicado.
- Fora do escopo: P2 do agente, Meta, ERP, automação de marketing,
  disparos em massa, estoque avançado, objetos personalizados,
  plataforma no-code e novos provedores financeiros.

## Pendências herdadas, registradas na publicação da beta.19

- CI do `main`:
  - `MessageList.spec.js`, com cinco testes de links (já falhava na
    beta.18);
  - `Line::IncomingMessageService`, com sete exemplos;
  - extrator de PDF do Agente de IA, com um exemplo;
  - sete ofensas de RuboCop em arquivos do agente;
  - aviso do `bundle-audit` para `action_text-trix` (atualizar para
    2.1.20 ou superior).
- Vite: chunks acima de 500 kB, ainda sem medição de impacto.
- Validação em dispositivos físicos e com leitores de tela ainda não
  realizada.

## Laboratório

O laboratório usa `eixo-f2-pg`, `eixo-f2-redis`, `eixo-f42-dev` e
`eixo-f42-loopback-http`, com o clone fictício `eixo_f42_visual` em
`http://127.0.0.1:31634`. A árvore da F5 é exportada para
`/candidate-f5` no contêiner, com `node_modules` ligado a `/build`, e o
bundle vai para `public/vite-f5`. O servidor guarda o PID em
`/tmp/f5-browser.pid`. Para trocar o bundle: copiar os arquivos
alterados, rodar `pnpm exec vite build --mode production` com
`VITE_RUBY_PUBLIC_OUTPUT_DIR=vite-f5` e reiniciar o servidor com as
variáveis da seção "Homologação local concluída" da Fase 4, trocando o
diretório e a saída.

Vitest e ESLint rodam no contêiner sem rede `eixo-b19-static`
(`/candidate` em LF, com o volume `p13-node_modules`). Depois de uma
hora ele para sozinho, e `docker start` o reabre. No worktree, o
`node_modules` é uma junction para o da Fase 4, o que permite rodar os
hooks.

Primeiro acesso: `tmp/f51-first-access-fixture.rb` cria uma conta pelo
`AccountBuilder`, como no cadastro, e `tmp/f51-walk.cjs` percorre o
onboarding e as telas no Chromium. Variáveis: `F51_FLOW=1` conclui o
onboarding, `F51_PAGES` lista as rotas e `F51_WAIT` define a espera. O
`NODE_PATH` aponta para `../fase4-worktree/tests/playwright/node_modules`.

## F5.1 — primeiro acesso, unidade 1

O percurso com uma conta recém-criada mostrou:

1. **Título ilegível.** O título do guia "Primeiros passos" aparecia
   escuro sobre o cartão azul-marinho, porque o estilo global de `h1`
   anulava o `text-white` herdado.
2. **Guia voltado ao atendimento.** Eram essenciais o Perfil (concluído
   só com site cadastrado), o Canal, a Equipe (concluída só com mais de
   um usuário) e o Funil. Quem trabalha sozinho e ainda não conectou
   canal recebia lembretes de passos desnecessários para vender. A seção
   comercial vinha por último e não havia passo de cobrança.
3. **Canal repetido.** A página inicial pedia "Conectar canal" em três
   blocos. Um deles, "O que precisa da sua atenção", contrariava a regra
   do próprio código de não repetir o que outro bloco já mostra.
4. **Defeito anterior do guia.** "Pular por enquanto" e "Já fiz isso"
   avançavam dois passos quando o passo exibido era o padrão.

Correções:

- O título do guia recebeu cor explícita e o brilho decorativo saiu,
  conforme o DESIGN.md.
- A ordem do guia agora é Espaço de trabalho, Para o seu negócio e
  Atendimento. Os essenciais passam a ser Perfil, Funil e o novo
  **Recebimento por Pix**, que leva à tela de Pix e é detectado pelo
  recebedor configurado. Canal e Equipe continuam como recomendados.
- O Perfil é concluído quando o onboarding termina, porque o formulário
  já confirma empresa, idioma e fuso. O site continua opcional.
- O guia abre no primeiro passo essencial pendente e fixa o passo
  exibido antes de mudar o estado dele.
- O aviso de canal repetido saiu da página inicial. A chave
  `HOME.INSIGHTS.NO_INBOX` foi removida de `en` e `pt_BR`.
- O texto do onboarding passou a ser "Funil de vendas, Pix, canais e
  equipe, no seu ritmo".

Validação:

- **Vitest:** 26 testes aprovados no guia e na página inicial, com
  novos casos para a ordem, os essenciais, o perfil sem site e a
  detecção do Pix.
- **ESLint:** zero erros. Fica um aviso existente de chave dinâmica.
- **Build:** o bundle `vite-f5` foi compilado.
- **Chromium:** com contas novas, em 1440 px claro e 390 px escuro, o
  Perfil aparece concluído (1 de 14), o guia abre no Funil, pular o
  Funil leva ao Pix e a página inicial sugere Funil e Pix, sem o aviso
  repetido. Não houve erros de console. Evidências em `tmp/f51-walk`
  (antes), `tmp/f51-after` e `tmp/f51-final-*` (depois).

## Próxima ação

F5.1, unidade 2. Hoje, em 390 px, a página inicial de uma conta nova
abre com Tarefas, Conversas e quatro indicadores de atendimento
zerados, e o cartão com os passos comerciais fica abaixo da dobra.
Avaliar se esse cartão deve subir enquanto houver passos essenciais
pendentes. Depois disso, percorrer o primeiro contato, a primeira
negociação, a primeira proposta e a primeira cobrança, e registrar onde
a pessoa fica sem saber o próximo passo.
