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

## Próxima ação

F5.1: percorrer o primeiro acesso de uma conta nova no laboratório CE e
registrar os pontos em que a pessoa fica sem saber o próximo passo.
