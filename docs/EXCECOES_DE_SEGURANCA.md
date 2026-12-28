# Exceções de segurança

Registro dos avisos de dependências aceitos temporariamente no
`.bundler-audit.yml`. Cada exceção vale só para o aviso indicado, tem
data de revisão e condição de remoção. Nenhuma desativa o
`bundle-audit` nem muda os critérios do CI.

## GHSA-gp6v-qjfx-hrxc — jwt (exceção retirada em 28/12/2026)

O mantenedor publicou a correção em 2.10.4 em 25/12. O lock da candidata passou a exigir
2.10.4 ou superior dentro da série 2.x, e a exceção foi retirada do bundle-audit.
A checagem numérica do EIXO permanece ativa. A análise abaixo registra a decisão original.

| Campo | Valor |
|---|---|
| Aviso | [GHSA-gp6v-qjfx-hrxc](https://github.com/jwt/ruby-jwt/security/advisories/GHSA-gp6v-qjfx-hrxc), publicado em 24/11/2026, sem CVE |
| Dependência | `jwt` (ruby-jwt) |
| Versão instalada | 2.10.3 |
| Versão corrigida | 3.3.1. Não há correção na série 2.x. |
| Severidade | Baixa, CVSS 3.1 de 3,7 (`AV:N/AC:H/PR:N/UI:N/S:U/C:N/I:L/A:N`) |
| Autorização | Responsável pelo projeto, de forma condicionada, em 22/12/2026 |
| Revisão | 22/12/2026 |
| Reavaliação | até 21/01/2027 |

### O que é

Ao decodificar, a biblioteca compara o `nbf` (Not Before) com
`String#to_i`. Um `nbf` presente mas não numérico (por exemplo `"never"`)
vira 0, a comparação passa e o token é aceito antes do tempo. A falha
exige um token **assinado com a chave válida**. O `exp` não é afetado: o
mesmo erro faz o token parecer vencido.

Reproduzido no laboratório com a 2.10.3: um token HS256 com
`nbf="never"` é aceito pelo `JWT.decode`, e o mesmo token é recusado pela
estratégia do EIXO (`JWT::InvalidPayload`).

### Por que não atualizar agora

As versões mais recentes das dependências já aceitam a `jwt` 3. A
correção é possível, mas exige uma atualização coordenada:

- `jwt` 2.10.3 → 3.3.1 (versão major; a 3.0 remove APIs como
  `JWT::Verify`);
- `omniauth-google-oauth2` 1.1.3 → 1.2.x (a 1.1.3 usa `JWT::Verify`);
- `googleauth` 1.11.2 → 1.15 ou superior (aceita `jwt < 4`);
- `signet` 0.17.0 → 0.21 ou superior;
- `twilio-ruby` 7.6.0 → 7.10 ou superior;
- `web-push` 3.0.1 → 3.0.2 ou superior (exige `jwt ~> 3.0`);
- a restrição `jwt ~> 2.10` do `Gemfile`.

Essas gems sustentam o login com Google, o Google Cloud (armazenamento,
Dialogflow, tradução), o Twilio e as notificações push. Nesta etapa é
proibido fazer chamadas reais a esses serviços, então a atualização não
poderia ser validada além dos testes com simulação. Como a falha não é
explorável no EIXO (abaixo), a troca fica para uma atualização dedicada,
com tempo para validar cada integração.

### Pontos de JWT analisados

**Recebem tokens assinados por terceiros:**

- `ContactIdentity::Strategies::JwtStrategy`: identidade do contato
  enviada pelo site do cliente e assinada com a chave da caixa de
  entrada. É o único caminho em que outro sistema emite o token. A
  estratégia decodifica com `verify_not_before: false` e
  `verify_expiration: false`, e em seguida chama
  `JWT::Claims.verify_payload!(claims, :numeric, :exp, :nbf)`. O
  verificador `:numeric` roda primeiro e recusa qualquer `exp`, `iat` ou
  `nbf` presente que não seja número, inclusive `null`, antes da
  comparação de tempo. **Mitigado.**

**Tokens que o próprio EIXO emite e verifica (HS256):**

- `BaseTokenService` (widget e MFA), assinado com o `secret_key_base`.
- Estado do OAuth de Instagram, Linear, Shopify e TikTok, assinado com o
  segredo do app.

Esses tokens nunca carregam `nbf`. Sem a chave, ninguém consegue montar
um token aceito, com ou sem `nbf`. **Não exposto.**

**`id_token` lido sem verificar a assinatura:**

- `GoogleCalendar::CallbacksController#token_email`,
  `OauthCallbackController#users_data` e a gem
  `omniauth-google-oauth2`.

O token vem da resposta da troca do código de autorização feita pelo
servidor do EIXO com o provedor, autenticada pelo segredo do cliente, e
não do navegador. A confiança vem dessa troca, não só do HTTPS: quem está
de fora não consegue colocar um token nessa resposta. Os dois
controladores nem leem o `nbf`. A gem confere o `nbf` com a função
afetada, mas o Google emite `nbf` numérico (quando emite).
**Não exposto.**

**Dependências sem uso pelo EIXO no caminho de decodificação:**

- `googleauth` (`IDTokens`) e `signet` (`decoded_id_token`): sem chamadas
  no código.
- `twilio-ruby` (`TokenAuthStrategy`): o EIXO usa SID e token da conta,
  não a estratégia por JWT.
- `web-push` e `oauth2`: só codificam.

### Testes

Em `spec/services/contact_identity/strategies/jwt_strategy_spec.rb`, os
tokens com `nbf` inválido são montados à mão e assinados com a chave da
caixa, porque o `JWT.encode` recusa esses valores:

- `nbf` numérico já atingido: aceito;
- `nbf` no futuro: recusado;
- `nbf` como texto não numérico, texto vazio, texto numérico, nulo,
  booleano, lista e objeto: recusado;
- `exp` não numérico: recusado;
- token vencido: recusado (teste já existente);
- token válido e token sem `nbf`: aceitos, pois o `nbf` continua
  opcional.

`spec/services/contact_identity`: 67 exemplos, 0 falhas.

### Risco residual

Baixo. Um token com `nbf` malformado só seria aceito em um caminho que
verifique a assinatura, confie no `nbf` e receba tokens emitidos fora do
EIXO sem a checagem numérica. Hoje esse caminho não existe. O risco
reaparece se um novo ponto de decodificação for criado sem a checagem
`:numeric`.

### Condição de remoção

Remover a exceção quando a atualização coordenada acima for aplicada e o
`bundle-audit` passar sem ela, ou antes, se surgir uma correção
compatível com a série 2.x. Novos avisos do `jwt` não estão cobertos por
esta exceção.

## Exceções retiradas em 24/12/2026

Com a base de avisos do dia e o `Gemfile.lock` da beta.25, a auditoria sem nenhuma exceção aponta só o
jwt. As outras seis já estavam corrigidas nas versões instaladas e saíram do `.bundler-audit.yml`:

| Aviso | Corrigido em | Instalado |
|---|---|---|
| CVE-2021-41098 | nokogiri 1.12.5 | 1.19.7 |
| GHSA-57hq-95w6-v4fc | devise 5.0.3 | 5.0.4 |
| GHSA-jp94-3292-c3xv | devise 5.0.4 | 5.0.4 |
| CVE-2026-67987, CVE-2026-67989, CVE-2026-67991 | ruby_llm 2.0 | 2.1.1 |

## Alertas avaliados sem exceção

Alertas que o Dependabot abriu no `main` depois do merge da beta.20
(23/12/2026). Nenhum entrou no `.bundler-audit.yml`, porque o Dependabot
não bloqueia o CI. Ficam registrados para não parecerem ignorados.

- **axios 1.20.0, GHSA-6746-99mh-37fc (alta):**
  - O problema exige que outra falha polua `Object.prototype` e que a
    requisição use o adaptador `fetch` com `AbortSignal`.
  - O painel não define adaptador, então usa XHR no navegador, que o
    aviso lista como não afetado.
  - Mesmo assim foi **atualizado para 1.21.0**, com as mesmas
    dependências, antes da tag.
- **domutils 3.1.0, GHSA-42h4-gpjh-8xhf (alta) e dois médios:**
  - Consumo excessivo de CPU com HTML muito aninhado.
  - Chega só pelo `eslint-plugin-html`, ferramenta de lint que analisa o
    código do próprio repositório no desenvolvimento e no CI. Não vai
    para a imagem de produção nem processa dados de usuários. **Não
    aplicável.**
  - A correção (domutils 4.1, só ESM) exige trocar o
    `eslint-plugin-html` e o `htmlparser2` de versão major. Fica para a
    atualização das ferramentas de lint, com reavaliação até 21/01/2027.

### Revisão de 23/12/2026 (beta.21)

Todos os avisos abertos do `pnpm audit` foram **corrigidos por atualização**.
Nenhuma exceção nova.

| Pacote | Aviso | Severidade | Explorável no EIXO? | Versão |
|---|---|---|---|---|
| `semver` | GHSA-rfgr-cjwv-66j6 | Média (6,2) | Não: só lê a versão da própria instalação | 7.8.6 e 6.3.2 |
| `postcss-selector-parser` | GHSA-67xj-gfww-g738 | Média (5,9) | Não: só na montagem, com o CSS do repositório | 6.1.6 |
| `axios` | GHSA-26pv-57r2-4g6r | Média | Pouco provável: o painel usa `baseURL` `/`, a condição do aviso, mas os caminhos começam em `/api/…`, fixos no código. Era o de maior alcance, porque as chamadas levam a sessão da pessoa | 1.22.0 |
| `parse5` | GHSA-wp8c-jm64-5g84 | Alta | Não: testes e lint | 8.1.1 |
| `domutils` | GHSA-42h4-gpjh-8xhf e outros cinco | Alta e média | Não: só no lint | 4.1.0 |

- A imagem de produção não tem `node_modules`. `axios` e `semver` chegam ao
  navegador dentro do JavaScript do painel.
- A atualização do `domutils`, antes adiada, funciona com o `htmlparser2`
  atual. Instalação limpa em Node 24.22.1: ESLint sem erro e 6.302 testes do
  painel aprovados.

### Revisão de 24/12/2026 (beta.25)

Os oito alertas abertos no GitHub, e dois avisos que surgiram no mesmo dia, foram **corrigidos por
atualização**. Todos vinham de `tests/playwright`, usado só em desenvolvimento e na CI. A imagem de
produção não tem essa pasta. Nenhuma exceção nova.

| Alerta | Pacote | Severidade | Exploração | Versão |
|---|---|---|---|---|
| 173, 174 | `fast-uri` (GHSA-333x-w4r6-6crp, GHSA-xhq7-xmqj-769h) | Baixa | Exige validar endereços de terceiros. Os testes só leem esquemas do repositório | 3.1.9 |
| 175, 200 | `fast-uri` (GHSA-w74x-v6f9-j3xg, GHSA-wjr9-j795-jxcr) | Média | Idem | 3.1.9 |
| 176, 178 | `minimatch` (GHSA-g3hv-75wg-m249, GHSA-c859-jr93-m5j4) | Média | Exige um padrão de arquivos hostil. Os padrões são do repositório | 11.0.10 |
| 170, 171 | `brace-expansion` (GHSA-q2hr-2g5m-vwhr) | Média | Idem | 5.1.6 e 1.1.21 |
| — | `minimatch` (GHSA-3924-r96c-gp9w) | — | Idem | 11.0.10 |
| — | `semver` (GHSA-rfgr-cjwv-66j6) | Média | Idem | 7.8.6 |

`pnpm audit` fica sem avisos na raiz e em `tests/playwright`. No GitHub, os alertas só fecham quando a
correção chega à `main`.
