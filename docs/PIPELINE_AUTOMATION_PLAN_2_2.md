# Frente 2 — Sub-fase 2.2: Sugestão de campos com IA

> Plano da segunda metade da Frente 2 (IA de vendas). A 2.1 (lead scoring) foi
> entregue no commit `de0cb6515`. Este documento registra as decisões
> confirmadas e o desenho da sugestão de campos sob demanda.

## Objetivo

Ajudar o vendedor a preencher o negócio a partir do que o cliente já disse na
conversa. O usuário pede sugestões explicitamente (botão "Sugerir com IA") e o
backend devolve valores propostos **sem gravar nada** — o vendedor revisa,
edita e salva pelo fluxo normal de edição do negócio.

## Decisões confirmadas (usuário)

- **Campos sugeridos**: `value`, `expected_close_date`, `probability` e
  `source`. (`custom_attributes` foi descartado: o formulário de negócio não
  tem editor de atributos, então a sugestão não teria como ser aplicada.)
- **Sob demanda**: botão explícito; nada é sugerido automaticamente.
- **Endpoint devolve sugestões, não grava**: o retorno preenche o formulário;
  a persistência continua sendo o `PATCH /deals/:id` de sempre.
- **Gate**: `captain_integration` **+** `crm_pipeline`.

## Desenho

### Backend

Nova rota (member), reaproveitando o controller de negócios:

```ruby
resources :deals, only: [...] do
  member do
    post :suggest, to: 'deals/suggestions#create'
    ...
  end
end
```

- `Api::V1::Accounts::Deals::SuggestionsController#create`
  - Herda `EnterpriseAccountsController` e inclui os concerns de gate/erro já
    usados pelo `DealsController` (`CrmPipelineFeatureGate`,
    `CrmPipelineErrorHandler`).
  - `before_action :check_authorization`, `fetch_deal`.
  - Se `captain_integration` estiver desligado (ou sem chave), responde `422`
    com `render_could_not_create_error` — o botão só aparece quando a feature
    está ativa, mas o endpoint não confia no cliente.
  - Delega para `CrmPipeline::Deals::FieldSuggestionService`.
  - Responde JSON com `payload.suggestions` (não usa o `_deal` partial).

- `CrmPipeline::Deals::FieldSuggestionService < Llm::BaseAiService`
  - Feature LLM `deal_field_suggestion` em `config/llm.yml`.
  - `initialize(deal:)`; monta contexto com o negócio, o contato e as
    **últimas mensagens da conversa** associada (é daí que saem `value`,
    `source` e `custom_attributes`).
  - Usa `json_chat` + `sanitize_json_response`; valida e normaliza cada campo.
  - **Nunca escreve** no negócio.
  - Degrada com elegância: sem chave/erro do LLM → `{ suggestions: {} }`.

- Novo prompt `deal_field_suggestion` em
  `Captain::Llm::SystemPromptsService`: instrui o modelo a devolver JSON com
  apenas os campos que ele consegue inferir do contexto (omite os incertos,
  não inventa), com `value` numérico, `expected_close_date` em `YYYY-MM-DD`,
  `probability` 0–100 e `source` curto.

- Contrato de resposta:
  ```json
  {
    "payload": {
      "suggestions": {
        "value": 45000,
        "expected_close_date": "2026-12-20",
        "probability": 60,
        "source": "Indicação"
      }
    }
  }
  ```
  Campos não inferidos são omitidos.

### Frontend

- `CrmDealsAPI.suggest(id)` → `POST /deals/:id/suggest`.
- Botão **"Sugerir com IA"** no `DealForm.vue`, visível só em edição e quando
  `captain_integration` + `crm_pipeline` estão ativos (`useAccount`).
- Ao receber as sugestões, preenche os campos correspondentes do formulário
  (sem salvar). Mostra um aviso de que os valores vieram da IA e precisam de
  revisão.
- i18n em `CRM.FORM.SUGGEST_*` (apenas `en.json`/`en` do backend; demais
  locales via Crowdin).

## Testes

- `FieldSuggestionService`: parsing/normalização, omissão de campos incertos,
  degradação sem LLM, não-gravação.
- `SuggestionsController`: 200 com sugestões, 403 sem `crm_pipeline`, 422 sem
  `captain_integration`/chave, 404 para negócio de outra conta.
- Frontend: `DealForm` mostra o botão só com as features ativas, chama a API e
  preenche os campos do formulário.

## Fora de escopo

- Aplicação automática (sem revisão) das sugestões.
- Sugerir `name`, `pipeline`/`stage`, `contact`/`company`/`assignee`.
- Sugerir `custom_attributes` (o formulário não tem editor de atributos).
- Reescorar o lead score a partir das sugestões (a 2.1 já reage a
  `value`/`expected_close_date` quando salvos).
