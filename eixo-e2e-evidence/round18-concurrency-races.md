# Rodada 18 — Carga e corrida (Frente 4): oversell de estoque e sincronismo do calendário

Data: 2026-12-04 · Stack de teste `eixoot_modtest` · `http://localhost:3100`

Frente 4 do plano de prontidão: **reprocessar os cenários de concorrência** depois
das correções das rodadas anteriores — o estoque do Catálogo (oversell) e o
sincronismo do Google Calendar (evento remoto duplicado) — com usuários reais
simultâneos, e cobrir cada cenário com um teste que **falha sem a proteção**.

Os testes rodam fora da transação de rollback do RSpec, porque escritores
concorrentes precisam de conexões de verdade para competir pelo mesmo registro.

---

## 1. Oversell de estoque (`Catalog::StockMovements::CreateService`)

A correção da rodada 2 (`46a38ce`) passou a travar a linha do produto dentro do
serviço, antes de reler o estoque em `enough_stock_available` e aplicar o delta:

```ruby
movement.catalog_product.with_lock do
  movement.save!
  apply_stock_change!(movement)
end
```

Teste novo: `spec/enterprise/services/catalog/stock_movements/create_service_spec.rb`.

- **Carga**: 20 `exit` de 1 unidade disparados ao mesmo tempo contra um produto com
  `stock_quantity = 10`.
- **Resultado com o lock**: exatamente **10 committed**, 10 recusados com
  `ActiveRecord::RecordInvalid`, estoque final **0** e exatamente 10 movimentos
  persistidos. Nunca negativo.
- **Sem o lock** (verificado removendo o `with_lock` só no checkout de teste):
  **20 committed**, `successes * quantity = 20 > 10` — oversell clássico por
  *lost update* (todos leem 10 antes de qualquer escrita).
- **Variante**: 6 `exit` de 4 unidades contra variante com estoque 10 → 2 committed,
  saldo 2. Sem o lock, 6 committed. A validação de variante também está coberta.

## 2. Sincronismo do Google Calendar (`GoogleCalendar::EventSync`)

**Bug real encontrado.** O `CalendarEvent` enfileira `CalendarEventSyncJob` a cada
`after_commit` de criação/atualização. Dois jobs do **mesmo** evento podiam rodar
ao mesmo tempo (ex.: criar o evento e logo atualizá-lo). Ambos liam
`google_event_id` em branco e chamavam `create_event`, produzindo **dois eventos
remotos** — um deles órfão (a cópia que fica fora do EIXO). O `EventSync` não
serializava nada.

Correção (`ad303ce3a`): envolver o upsert no lock da linha do evento; o lock também
recarrega o registro, então a segunda execução enxerga o `google_event_id` que a
primeira gravou e faz `PATCH` em vez de criar de novo:

```ruby
event.with_lock do
  detach_from_previous_calendar
  return if target_connection.blank?

  response = synced_in_target? ? patch_event : create_event
  apply_response(response)
end
```

Teste novo: `spec/enterprise/services/google_calendar/event_sync_concurrency_spec.rb`.

- **Corrida**: duas sincronizações simultâneas do mesmo evento recém-criado.
- **Com o fix**: exatamente **1 `post` (create)** e **1 `patch`**, um único
  `google_event_id` gravado e a conexão dona correta.
- **Sem o fix**: **2 `post`** — dois eventos remotos criados (teste falha).

O lock é por evento (não global): sincronizações de eventos diferentes seguem em
paralelo; apenas o mesmo evento serializa. É aceitável segurar a linha durante a
chamada HTTP porque o escopo é um único evento e evita cópias duplicadas.

## 3. Observações

- **Consulta/agendamento não tem checagem de conflito** (mesmo profissional, mesmo
  horário): `Consultation` e `CalendarEvent` não validam sobreposição. Isso não é
  uma corrida — acontece também em sequência — e é uma decisão de produto
  (impedir double-booking do profissional). **Não alterado** nesta rodada.
- **Achado de teste (não de produto)**: `association.delete_all` numa associação
  com `dependent:` **nulifica a foreign key** (`UPDATE ... SET account_id = NULL`)
  em vez de apagar as linhas, então as specs não transacionais limpam com
  `Model.where(account_id: ...).delete_all`.
- **Sem rebuild de imagem**: apenas `git reset --hard origin/main` + restart do
  container Rails (`eixoot_modtest-rails-1`).

## 4. Validação

- `spec/enterprise/services/catalog/stock_movements/create_service_spec.rb` → 2/2.
- `spec/enterprise/services/google_calendar/event_sync_concurrency_spec.rb` → 1/1.
- Regressão focada (calendário + estoque, incl. specs existentes): **55 exemplos,
  0 falhas**.
- RuboCop: nenhuma ofensa nova (`event_sync.rb` mantém as 6 do HEAD; as duas specs
  novas, 0 ofensas).
- Verificação negativa: com os locks removidos no checkout de teste, as duas specs
  de corrida **falham** (oversell de 20 > 10; 2 eventos remotos) — logo são
  regressões de verdade.
- GUI (app reiniciado em `ad303ce3`): Caixa de Entrada, Catálogo, Agenda
  (`/calendar/events`) e CRM carregam; **0 erros de console**.

## 5. Commits

- `1ebb79359` test(catalog): add concurrent stock exit regression
- `ad303ce3a` fix(calendar): serialize event syncs to avoid duplicate remote copies
