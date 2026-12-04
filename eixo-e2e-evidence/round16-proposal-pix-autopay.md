# EIXO — rodada 16: Pix a partir da proposta + baixa automática no financeiro

Data: 2026-12-03/04 · Branch: `main` · Base: `31f974cc1`
Testes na GUI em `http://localhost:3100` — conta 1 "Aurora Ambientes"
(`pt_BR`, tema escuro, todos os módulos), stack `eixoot_modtest`.
Dados de teste preservados (inbox 179/180; nada foi limpo).

Objetivo: fechar o gancho entre **proposta aceita → cobrança Pix → recebimento no
financeiro** sem digitação dupla. É o trecho que a secretaria mais repete no dia a
dia: o cliente aceita, ela cobra e depois precisa dar baixa do valor.

---

## 1. O que foi implementado

### 1.1 Gerar Pix direto da proposta aceita

Na tela de detalhe da proposta (`/proposals/:id`), quando o **status é "Aceita"**,
aparece o botão **"Gerar Pix desta proposta"**. Ele abre o formulário de cobrança
já **pré-preenchido** com o que já existe na proposta:

- **Descrição** = título da proposta;
- **Valor** = total da proposta (R$ 2.490,00 no caso E2E);
- **Contato**, **Negociação** e **Proposta** vinculados.

A secretaria só informa a **chave Pix**, o **nome** e a **cidade do recebedor** e
salva. Antes isso era "abrir o Pix, copiar o valor, escolher o contato" — retrabalho
com risco de erro.

Arquivos:

- `app/javascript/dashboard/routes/dashboard/proposals/pages/ProposalDetailPage.vue`
  (botão, `pixPrefill`, `handlePixSubmit`, reaproveita `PixChargeFormDialog`);
- `app/javascript/dashboard/i18n/locale/{en,pt_BR}/proposals.json`
  (`DETAIL.GENERATE_PIX`, `GENERATE_PIX_SUCCESS`, `GENERATE_PIX_ERROR`).

> O formulário é **o mesmo** do módulo Pix (`PixChargeFormDialog`/`PixChargeForm`),
> então validações, máscara e i18n continuam num só lugar.

### 1.2 Baixa automática: Pix pago → receita lançada

Ao marcar uma cobrança como **paga** (pela tela de detalhe ou pelo webhook de
confirmação do banco), o sistema lança o recebimento **automaticamente** no
financeiro, vinculado à cobrança.

- `enterprise/app/models/pix_charge.rb`: `has_one :finance_transaction,
  dependent: :nullify` + `after_commit :record_finance_income, on: %i[create
  update], if: :just_paid?`. O gatilho é `after_commit` e não rollback do
  pagamento: se o lançamento falhar, a confirmação do Pix continua válida e o
  lançamento é reprocessável.
- `enterprise/app/services/finance/record_pix_income.rb` (novo
  `Finance::RecordPixIncome`): monta o lançamento de **receita**, **pago**,
  com a data efetiva (`paid_at`), contato e negócio da cobrança, descrição
  reaproveitada e **conta financeira ativa** de destino.
- `enterprise/app/models/finance_transaction.rb`: `belongs_to :pix_charge,
  optional: true` e o vínculo entra em `associations_must_belong_to_account`.
- Migração `db/migrate/20261203160000_add_pix_charge_to_finance_transactions.rb`:
  `finance_transactions.pix_charge_id` com **índice único**.

### 1.3 Garantias de correção

- **Idempotência**: o serviço sai cedo se a cobrança já tem lançamento; o índice
  único em `pix_charge_id` é a última linha de defesa contra lançamento duplo
  (webhook repetido, clique duplo, reentrega).
- **Moeda**: a conta de destino é escolhida pela **moeda da proposta** quando há
  uma; sem dica de moeda, cai na primeira conta ativa. Assim um Pix de proposta em
  USD não cai numa conta BRL.
- **Sem conta financeira**: se o módulo Financeiro ainda não foi configurado, a
  cobrança é **paga normalmente** e o lançamento é **pulado em silêncio** — não se
  perde a confirmação do pagamento por falta de conta.
- **Saiu do estado pago**: `just_paid?` compara a transição, então editar uma
  cobrança já paga não cria outro lançamento nem reescreve.

---

## 2. Validação

### 2.1 Testes automatizados

- `spec/enterprise/models/pix_charge_spec.rb` (bloco `automatic finance income`,
  4 exemplos) e `spec/enterprise/services/finance/record_pix_income_spec.rb`
  (5 exemplos) — cobrem: cria o lançamento ao pagar, não duplica em edição,
  não reescreve ao sair de pago, escolhe conta da moeda e pula sem conta.
- Focados na mesma rodada: Pix (modelo/controller/webhook) + financeiro
  (`summary`) → **53 exemplos, 0 falhas**.
- RuboCop: **6 arquivos, 0 ofensas** (incluindo `Style/ClassAndModuleChildren`
  compacto no serviço e `Lint/AmbiguousBlockAssociation` nos specs).
- Migração aplicada em dev e test (`db:migrate`), coluna confirmada no Postgres.

### 2.2 Ponta a ponta pela GUI (conferido no banco)

| Passo | Ação na GUI | Registro | Banco |
|---|---|---|---|
| 1 | Proposta **Aceita** (`/proposals/4`) → "Gerar Pix desta proposta" | form abre pré-preenchido | valor `2490`, descrição e contato da proposta |
| 2 | Preencher chave/nome/cidade → **Salvar** | `PixCharge#84`, `status=pending` | `proposal_id=4`, `contact_id=38` |
| 3 | Detalhe do Pix: dropdown de situação → **Pago** | cobrança paga | `PixCharge#84` `status=paid`; `FinanceTransaction#87` criado sozinho |
| 4 | `/finance/overview` | lançamento na lista | **Receita · Pago · R$ 2.490,00 · conta E2E WhatsApp**; RECEITAS R$ 6.972 → R$ **7.222**, SALDO R$ **6.872** |

Conferência no banco (`rails runner`): `FinanceTransaction#87`
`kind=income`, `status=paid`, `amount=2490.0`, `pix_charge_id=84`,
`finance_account_id=2` ("Conta E2E WhatsApp", BRL), `paid_at` preenchido.
O `Finance::Summary` do backend passou a somar `paid=6972` (4482 anterior + 2490
novo), batendo com a tela.

---

## 3. Arquivos

- `db/migrate/20261203160000_add_pix_charge_to_finance_transactions.rb`,
  `db/schema.rb`
- `enterprise/app/models/pix_charge.rb`,
  `enterprise/app/models/finance_transaction.rb`
- `enterprise/app/services/finance/record_pix_income.rb`
- `app/javascript/dashboard/routes/dashboard/proposals/pages/ProposalDetailPage.vue`
- `app/javascript/dashboard/i18n/locale/{en,pt_BR}/proposals.json`
- `spec/enterprise/models/pix_charge_spec.rb`,
  `spec/enterprise/services/finance/record_pix_income_spec.rb`

Commit: `c9a3c044d` — *feat(finance): lançar recebimento automático de Pix pago e
gerar Pix da proposta*.

---

## 4. Observações / limites

- O vínculo `pix_charge_id` é único por lançamento; uma cobrança gera **um**
  recebimento. Se a regra de negócio for permitir mais de um lançamento por
  cobrança (ex.: parcelamento), o índice e o serviço precisam ser revistos.
- A baixa é **automática**, mas ainda **sem PSP**: quem confirma o pagamento é a
  marcação de status ou o webhook do banco/automação. Conciliação real por
  provedor segue como pendência (ver backlog, seção 4.3 de
  `secretaria-improvements.md`).
- A tela de resumo financeiro leva alguns instantes para refletir (é a chamada de
  `summary`, não cache) — no teste apareceu em ~30s do primeiro carregamento
  (Vite em dev), não por erro de dado.
