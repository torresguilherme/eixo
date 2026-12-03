# Auditoria da suíte de models dos módulos (backend)

Durante a validação E2E dos sete módulos rodei a suíte de models do enterprise
para saber se os specs acompanhavam o comportamento real.

```
bundle exec rspec spec/enterprise/models
```

Resultado inicial: **1070 exemplos, 12 falhas**.

## Falhas corrigidas (módulos em escopo)

Todas tinham a mesma raiz: os specs "rejects … from another account" criavam o
registro com `build`, então a `account` do factory ficava **não persistida**
(`account_id` nil) e a guarda `associations_must_belong_to_account` era
**ignorada** (`next if ... account_id.nil?`) — o registro ficava válido e a
asserção `not_to be_valid` falhava. Os specs irmãos (CalendarEvent,
FinanceTransaction, CatalogProduct) já passavam a conta persistida; estes não.

| Spec | Correção |
| --- | --- |
| `pix_charge_spec.rb:70` | passa `account: create(:account)` |
| `proposal_spec.rb:101` | passa `account: create(:account)` |
| `proposal_document_spec.rb:13` | passa `account: create(:account)` |

Os quatro testes de **totais da Proposta** (`proposal_spec.rb:29,37,45,53`)
falhavam com `Proposal items account must exist`: o item aninhado herdava o
`account_id` (nil) da proposta com conta não persistida. Passaram a usar uma
`let(:account) { create(:account) }`.

O teste de **escopo do Calendar** (`calendar_event_spec.rb:60`) falhava ao criar
o evento com `starts_at: 5.days.from_now` porque o `ends_at` ficava no valor do
factory (`1.day.from_now + 1.hour`), anterior ao início. Passou a informar
`ends_at` explicitamente. De quebra corrigi a ofensa `Rails/DurationArithmetic`
da linha 47 (`Time.current + 90.minutes` → `90.minutes.from_now`).

Verificação: **52 exemplos, 0 falhas** nos quatro arquivos; RuboCop sem ofensas.

## i18n de erros de validação (pt_BR)

O fix do Pix (`a1e6685`) traduziu as *mensagens* mas não os *nomes dos
atributos*, então saía "Pix key não pode ficar em branco". Adicionei
`activerecord.attributes` em pt_BR para `pix_charge`, `proposal`,
`proposal_item` e `proposal_document`. Exemplo agora:

```
Chave Pix não pode ficar em branco
Nome do recebedor não pode ficar em branco
Cidade do recebedor não pode ficar em branco
```

Coberto por um exemplo no `pix_charge_spec` que valida a mensagem localizada.

## Falhas restantes (fora dos sete módulos)

Reexecução completa: **1070 exemplos, 6 falhas**, todas em *audit log* e SAML:

- `account_saml_settings_spec.rb:69` (auto-geração de `sp_entity_id`)
- `account_spec.rb:300`, `account_user_spec.rb:67`, `inbox_spec.rb:267/309/361`
  (contagens de `AuditLog` — ex.: `expected: 1, got: 17`)

São dependentes de ordem/estado (a lista muda entre execuções) e não pertencem
aos módulos testados; ficam registradas aqui como observação, sem alteração.
