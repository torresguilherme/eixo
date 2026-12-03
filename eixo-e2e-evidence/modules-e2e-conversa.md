# E2E dos 7 módulos na instância com WhatsApp conectado

Ambiente: `eixoot_modtest` (app `http://localhost:3100`, conta 1 "Aurora Ambientes"), com a
conversa de WhatsApp real `Conversation 76` (contato Guilherme Torres) ativa. Conta com todos
os flags ligados: `crm_pipeline`, `catalog`, `tracking`, `proposals`, `pix`, `finance`,
`calendar`.

Cada módulo foi exercitado pela GUI e o resultado conferido no banco.

| Módulo | Ação GUI | Resultado (DB) |
|---|---|---|
| CRM | Criar deal (Nome + Valor) | `Deal id=119` "Deal E2E WhatsApp", US$ 1.500, stage "Novo lead", pipeline "Comercial 2026" |
| Catálogo & Estoque | Criar produto (Nome, SKU, Unidade, Preço) | `CatalogProduct id=2` "Produto E2E WhatsApp" |
| Rastreamento & Atribuição | Criar link de rastreamento | `TrackingLink id=2` "Link E2E WhatsApp" |
| Propostas & Documentos | Criar proposta + item | `Proposal id=2` "Proposta E2E WhatsApp" (item "Serviço E2E", 1 × 500) |
| Pix | Criar cobrança | `PixCharge id=2` R$ 350, `txid=E2EWA48370336` |
| Financeiro | Criar conta financeira | `FinanceAccount id=2` "Conta E2E WhatsApp" (BRL) |
| Agenda | Criar evento | `CalendarEvent id=2` "Visita técnica E2E" (03/12 10:00–11:00) |

## Integração com a conversa

O único vínculo conversa↔módulo que existe é **CRM ↔ conversa**. Testado ao vivo:

- Deal detail → aba **Conversations** → **Conversation ID** = `76` → **Associate**.
- Resultado: `DealConversation(deal_id: 119, conversation_id: 76)` e
  `Conversation.find(76).deals.first.name == "Deal E2E WhatsApp"`.
- A conversa aparece na lista com link **Open conversation** e ação **Remove**.

Os demais módulos (Catálogo, Rastreamento, Propostas, Pix, Financeiro, Agenda) **não têm UI
dentro da conversa** nem endpoints com `conversation_id`: eles ligam-se apenas a
`contact_id` / `deal_id` / `proposal_id`. Não há ação de "enviar ao WhatsApp" nesses módulos.

## Bugs encontrados (corrigidos)

### Pix: erro de validação não exibido + tradução faltando — CORRIGIDO (`a1e6685`)
Ao salvar uma cobrança com `txid` contendo hífens (`E2E-WA-...`), o modelo rejeita
(`TXID_FORMAT = /\A[A-Za-z0-9]{1,25}\z/`), mas:
- o formulário não mostrava o erro de campo — o diálogo apenas continuava aberto;
- o log registra `ActiveRecord::RecordInvalid: Translation missing:
  pt_BR.activerecord.errors.messages.record_invalid` (faltavam as mensagens de erro do Rails em pt_BR).

**Correção:** o formulário passou a espelhar os limites do backend (formato do `txid`,
tamanho de cidade/nome do recebedor/chave Pix) exibindo erro no próprio campo e desabilitando
o **Salvar**; e as mensagens padrão de erro do ActiveModel/ActiveRecord foram adicionadas para
`pt_BR` em `config/locales/activerecord.pt_BR.yml`.

Verificado ao vivo: `txid` com hífen → "Use apenas letras e números, até 25 caracteres…";
cidade > 15 → "A cidade do recebedor deve ter no máximo 15 caracteres"; e a mensagem do servidor
deixou de ser "Translation missing" (`Txid não é válido`). Spec `PixChargeForm.spec.js` (4 exemplos).

## Observações

- Nenhum erro 5xx nos módulos; o único erro de console recorrente é o baseline
  `404 /enterprise/api/v1/accounts/1/limits`.
- Os dados criados ficam na instância de teste (`eixoot_modtest`) e podem ser removidos depois.
