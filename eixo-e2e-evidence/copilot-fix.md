# Correção do Copilot (Copilot trava/quebra ao perguntar)

Instância testada: `eixoot_modtest` (módulos), `http://localhost:3100`, conta 1.

## Sintoma
Ao enviar uma pergunta no Copilot, o painel ficava "pensando" para sempre (primeira reprodução) ou
respondia "Houve um erro ao gerar a resposta" (após a primeira correção). Nunca retornava o conteúdo.

## Causa raiz (duas camadas)
1. O modelo configurado no Super Admin é `deepseek-ai/DeepSeek-V4.1-Flash` (gateway `https://api.river.ai`).
   Esse id não existe no registry embutido do RubyLLM, então `Llm::Models.temperature_for` e
   `RubyLLM.chat(model:)` levantavam `RubyLLM::ModelNotFoundError`. O `Captain::Copilot::TurnJob`
   esgotava as 3 tentativas e ficava em loop, deixando a UI "pensando".
2. Mesmo resolvendo (1), o Copilot usa `response_format: { type: 'json_object' }` no turno. Com esse
   parâmetro o gateway/modelo **parava de chamar as tools nativamente** e escrevia a chamada dentro do
   JSON de conteúdo (`{"content":"","tool_calls":[...]}`). O `TurnService#finish` lia `content` vazio,
   gerando a resposta vazia/erro.

Confirmação objetiva:
- `registry_find=not-found`; `plain_chat=RubyLLM::ModelNotFoundError`; `custom_ask=OK`
  com `provider: :openai, assume_model_exists: true`.
- Com tools e **sem** `response_format`, o modelo chamou `probe_lookup` nativamente (retorno 42) e
  respondeu "Hoje temos 42 conversas." Com `response_format: json_object`, não chamou a tool.

## Correção
- `lib/llm/models.rb`: `chat_options_for(model)` devolve `{ provider: :openai, assume_model_exists: true }`
  para modelos fora do registry; `temperature_for` tolera modelo ausente (`registry_temperature`/`registry_model?`).
- `enterprise/app/services/llm/base_ai_service.rb`, `lib/captain/base_task_service.rb`,
  `lib/integrations/llm_base_service.rb`: aplicam `chat_options_for` ao montar o chat.
- `enterprise/app/helpers/captain/chat_helper.rb`: para modelo custom (fora do registry), não envia
  `response_format`; o turno segue a instrução JSON do prompt, que o `parse_json_response` já trata.

## Verificação
- Specs: `spec/lib/llm/models_spec.rb`, `spec/lib/llm/feature_router_spec.rb`,
  `spec/enterprise/services/llm/base_ai_service_spec.rb`,
  `spec/enterprise/services/captain/copilot/turn_service_spec.rb` → 51 exemplos, 0 falhas.
- RuboCop: 8 arquivos, 0 offenses.
- E2E (Playwright, 3100): pergunta "Quantas conversas temos hoje?" → 1 etapa de tool executada e resposta
  final em pt-BR: "Hoje (02/12/2026) não há nenhuma conversa criada. O total de conversas com data de
  criação de hoje é 0." Sem erro/loop. Console: apenas o 404 baseline `enterprise/api/v1/.../limits`.
- i18n: adicionadas `CAPTAIN.COPILOT.ASK_PLACEHOLDER` e `CAPTAIN.COPILOT.OPEN` em `pt_BR/integrations.json`
  (o ask bar voltou a aparecer em português).
