# Enviar Proposta / Pix por WhatsApp dentro da conversa

## Objetivo

Até então os sete módulos novos só existiam em suas próprias telas: não havia
nenhuma ação dentro da conversa para enviar uma proposta ou uma cobrança Pix ao
cliente. Este fluxo adiciona essa ação ao menu "mais ações" do cabeçalho da
conversa.

## Comportamento

Menu **mais ações** (`MoreActions.vue`) ganhou dois itens, exibidos para
qualquer conversa:

- **Enviar Proposta**
- **Enviar Cobrança Pix**

Cada item abre um painel lateral (`SendRecordDialog.vue`) que:

1. Busca na API os registros **vinculados ao contato** da conversa
   (`GET /proposals?contact_id=…`, `GET /pix_charges?contact_id=…`).
2. Mostra um `Select` com os registros e um `textarea` **editável** já
   pré-preenchido com a mensagem padrão (título/valor + link público).
3. Ao clicar em **Enviar**, usa o pipeline normal de mensagens
   (`sendMessageWithData` → `MessageApi.create`) — o mesmo do compositor —, o
   que faz a mensagem sair pelo inbox conectado (no teste, Evolution/WhatsApp),
   com `private: false`.

Detalhes:

- O link público é montado a partir de `publicPath` (`/p/:token` e
  `/pix/:token`) com a origem da conversa, em
  `dashboard/helper/sharing/linkMessages.js`.
- Estado vazio explícito quando o contato não tem registros ("Vincule um
  contato a uma proposta/cobrança para enviá-la aqui").
- Rótulos das cobranças sem descrição incluem o valor e a data, para
  diferenciar entradas parecidas.
- i18n em `en` e `pt_BR` (`PROPOSALS.SHARE.*`, `PIX.SHARE.*`,
  `CONTACT_PANEL.SEND_PROPOSAL`, `CONTACT_PANEL.SEND_PIX_CHARGE`).

## E2E (GUI + banco)

- Conversa de teste: `Conversation 76` (display `/conversations/18`), contato
  `Guilherme Torres` (`Contact 88`).
- Dados vinculados ao contato 88: `Proposal 3` (`ORC-20261202-1238`, aceita),
  `PixCharge 2` (pendente) e `PixCharge 3` (paga).

| Passo | Resultado |
| --- | --- |
| Menu mais ações | Itens "Enviar Proposta" e "Enviar Cobrança Pix" presentes |
| Enviar Proposta → painel | Título "Enviar proposta"; opção `ORC-20261202-1238 · Proposta E2E Form · R$ 600,00`; mensagem com link `…/p/h4lIG9L-5qWY93oyJPI3JQ` |
| Enviar Proposta → Enviar | Mensagem `Message 112` (`outgoing`, `delivered`, `source_id` do Evolution) na conversa 76 |
| Enviar Cobrança Pix → painel | Título "Enviar cobrança Pix"; duas cobranças distinguidas por data; mensagem com link `…/pix/W16GdzmV0vjQLpwkYpG40w` |
| Enviar Cobrança Pix → Enviar | Mensagem `Message 113` (`outgoing`, `delivered`, `source_id` do Evolution) na conversa 76 |
| Estado vazio (Proposta) | Conversa 1 (contato `jane`, sem propostas): painel mostra o texto orientativo, sem `Select`/`textarea`, botão Enviar desabilitado |
| Estado vazio (Pix) | Mesma conversa para cobranças: texto orientativo, sem campos, botão Enviar desabilitado |

## Verificação

- Vitest do helper: `app/javascript/dashboard/helper/sharing/specs/linkMessages.spec.js`
  → **4 testes, 0 falhas**.
- Vitest de integração do menu: `MoreActions.spec.js` → **8 testes, 0 falhas**
  (inclui 3 novos: abre o diálogo de Proposta, abre o de Pix e fecha o menu
  após escolher a ação). O `SendRecordDialog` é substituído por um stub que
  expõe `open`, então o teste verifica `{ kind, conversationId, contactId }`.
- Vitest do diálogo: `SendRecordDialog.spec.js` → **5 testes, 0 falhas**
  (filtra por `contact_id`, pré-preenche o link público, envia pelo
  `sendMessageWithData`, trata erro do backend e mostra o estado vazio).
- Total dos specs da feature: **17 testes, 0 falhas**.
- ESLint nos arquivos alterados → **0 erros, 0 avisos**.

## Arquivos

- `app/javascript/dashboard/helper/sharing/linkMessages.js` (+ spec)
- `app/javascript/dashboard/components/widgets/conversation/SendRecordDialog.vue`
- `app/javascript/dashboard/components/widgets/conversation/MoreActions.vue`
- `app/javascript/dashboard/i18n/locale/{en,pt_BR}/{contact,proposals,pix}.json`

## Observações / limitações

- A lista é filtrada pelo contato da conversa. Propostas/cobranças sem contato
  vinculado não aparecem (o estado vazio orienta a vincular).
- O link usa `window.location.origin`; em produção o app precisa estar acessível
  publicamente para o cliente abrir no WhatsApp (mesma condição da página
  pública já existente).
- O envio reutiliza o inbox conectado; para WhatsApp não oficial depende da
  sessão do Evolution estar ativa.
