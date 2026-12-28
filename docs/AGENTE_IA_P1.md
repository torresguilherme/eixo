# Agente de IA — P1: decisões técnicas e critérios de aceitação

> **Candidata beta.26:** a importação de PDF de texto usa `pdf-reader` 2.18.0, com a correção
> do GHSA-ch63-h7wf-rxf2. Os documentos preservados durante a suspensão podem ser reprocessados
> por solicitação explícita. PDFs digitalizados ou protegidos por senha exigem uma cópia com
> texto extraível. O processamento de documentos é independente da ativação da IA automática.
> A geração de PDFs de propostas usa Prawn. [Fechamento da candidata](FECHAMENTO_PRONTIDAO_COMERCIAL_BETA_26.md).

Registro das decisões tomadas antes da implementação do P1 (central do agente de IA), aprovado em
2026-12-18. A proposta visual aprovada está nos mockups da "Central do agente de IA — proposta P1".
Cada subfase só começa depois que a anterior passou nos seus critérios.

## 0. Base e restrições

- Branch `feat/agente-ia-p1`, criada de `release/0.8.0-beta.15`. A Fase 2 (contexto comercial do CRM) está
  na `main` e fica fora do P1. A integração futura do P1 à `main` ocorre em uma etapa autorizada,
  após estabilização da beta.16.
- Nenhuma versão é publicada (tag, imagem, VPS) sem autorização explícita.
- Sem serviços pagos novos: nada de OCR, embeddings ou APIs de terceiros. Testes automatizados usam
  `spec/support/fake_ai_provider.rb`; chamadas reais ao provedor só com autorização.
- Meta não é configurada nem alterada.

## 1. Correções restantes da beta.15 (P1.0)

O que os dados das rodadas com o DeepSeek mostraram, e a correção de cada ponto:

| Caso | O que aconteceu | Correção |
|---|---|---|
| N2 | O cliente ignorou "qual é o seu nome?" e o agente perguntou de novo na resposta seguinte. A trava só barrava perguntar um dado **já conhecido** (`asks_known`). | Nova verificação `repeated_ask`: perguntar de novo um dado que ficou sem resposta na pergunta anterior. Regra padrão de nome passa a ser contextual. |
| N1, N3, N5 | Pediu o nome antes de responder (ou em vez de responder). Causa: regra padrão `ask_name` ("no começo da conversa, pergunte o nome"). | Configuração `name_timing`: `when_useful` (padrão), `early`, `never`. O padrão manda responder primeiro e só pedir dados pessoais quando forem necessários para continuar. |
| M4 | "Para 20 pessoas, o bolo de chocolate costuma atender bem" — afirmação de capacidade sem fonte; o 20 veio do cliente. | Verificação de atributos (seção 1.1). |
| M10 | Resposta correta descartada: "aqui do Cambuí" citando o endereço; "aqui" contou como palavra a encontrar na fonte. | Palavras funcionais (artigos, preposições, dêiticos) não entram na comparação. |

Cada caso vira um teste de regressão com a saída real do modelo gravada (`spec/services/ai_agents/real_model_regressions_spec.rb`),
junto com os casos já corrigidos na beta.15 (resposta vazia por raciocínio, formato resumido copiado do histórico,
código de fonte vazando, recusa de pagamento lida como confirmação, manipulação guardada na memória).

### 1.1 Afirmações sem fonte além de preço, pagamento e horário

Não é uma lista de expressões para cada tipo de frase. A verificação usa a **relação entre a entidade e a
fonte dela**:

1. O agente sabe quais entidades existem: produtos do catálogo, linhas de planilha (P1.2) e os dados
   do perfil da empresa (endereço, região atendida, entrega, pagamento).
2. Em cada frase da resposta que menciona uma entidade, uma **quantidade com unidade** (pessoas, fatias,
   kg, g, ml, litros, cm, m, m², km, unidades, peças, porções…) ou um **atributo de decisão de compra**
   (serve, rende, cabe, mede, pesa, dura, garantia, inclui, acompanha, tamanho, sabor…) tem que estar
   escrito **na fonte daquela entidade** — a descrição do produto, a linha da planilha ou o campo do perfil —,
   não em qualquer lugar do prompt.
3. Uma quantidade que só aparece na mensagem do cliente não serve de prova ("20 pessoas" do M4).
4. Abrangência (região atendida, entrega) só vale com a fonte de região/entrega.

O vocabulário de unidades e atributos é pequeno e fechado (unidades de medida e os verbos de
característica do português); a prova vem sempre da fonte estruturada. Quando a afirmação não se confirma,
o modelo recebe o motivo uma vez e deve **reconhecer que não tem a informação** ("isso eu preciso confirmar
com a equipe"); se insistir, a conversa vai para a equipe.

## 2. Modelo de dados

### 2.1 Agentes e canais (P1.1)

- `ai_agents` passa a ser o agente da empresa (identidade, comportamento, instruções). Uma empresa pode ter
  vários (comercial, suporte, financeiro, recepção).
- Nova tabela `ai_agent_channels`: `ai_agent_id`, `inbox_id` (**único**), `mode` (`auto` | `suggest` | `off`),
  `schedule` (`always` | `outside_business_hours`), e `settings` com o que o canal personaliza (regras extras,
  mensagem de transferência, instruções do canal).
- **Um agente por canal**: o índice único em `inbox_id` garante que só um agente responde por canal. Junto com a
  execução idempotente por mensagem (`ai_agent_runs`, já da beta.15) e a trava da conversa, uma conversa nunca
  tem dois agentes respondendo.
- **Pausa geral**: nova tabela `ai_account_settings` (uma linha por empresa) com `paused_at`/`paused_by`,
  limite mensal e alertas. A pausa é verificada antes de qualquer outra regra, em todos os agentes e canais.
- **Migração sem quebra**: cada agente atual ganha um canal com o seu `inbox_id`, modo `auto` (o
  liga/desliga do agente continua valendo) e o mesmo horário, e a versão 1 publicada com a configuração
  atual. A coluna `ai_agents.inbox_id` continua existindo (agora opcional) e é mantida igual ao
  primeiro canal, para que voltar à imagem da beta.15 continue funcionando. Ela sai numa migração posterior,
  depois que o P1 estiver estável.
- **Cuidados num retorno à beta.15** (`atualizar.sh --voltar` não desfaz migrações): a beta.15 lê só
  `ai_agents` e ignora canais, modos, rascunhos e a pausa geral. Então, depois de voltar: um agente
  responde só no seu primeiro canal; canais em `sugerir` ou `desligado` voltam a responder se o agente
  estiver ligado; a pausa geral deixa de valer (desligue os agentes um a um); e um rascunho não publicado
  nunca vale. Para voltar de vez, rode antes `db:migrate:down` desta migração: ela apaga canais, versões
  e configurações gerais, e remove agentes sem caixa (que a beta.15 não consegue representar).

### 2.2 Versões (P1.1)

- Nova tabela `ai_agent_versions`: número, `status` (`draft` | `published` | `archived`), `config` (cópia
  completa do comportamento: identidade, tom, emojis, tamanho, regras, instruções, FAQ, perfil, configurações
  por canal e as fontes de conhecimento fixadas), nota, autor e data de publicação.
- Os atendimentos reais leem **somente a versão publicada**. As colunas de `ai_agents` guardam a versão
  publicada (o que também mantém a compatibilidade com a beta.15).
- Editar cria ou atualiza o **rascunho** (um por agente). O Laboratório testa o rascunho ou a versão publicada.
- **Publicar** é explícito: copia o rascunho para o agente, grava a versão com nota e arquiva a anterior.
- **Restaurar** copia uma versão antiga para o rascunho; nada muda no atendimento até publicar.
- O que **não** é versionado, porque vale na hora para todas as versões: pausa geral, modo de cada canal,
  limites de consumo, desativação ou exclusão de fontes e exclusão de memória. Segurança e exclusão
  obrigatória sempre prevalecem sobre uma versão antiga.

### 2.3 Conhecimento (P1.2)

- `ai_knowledge_sources` (da empresa): nome, tipo, tamanho, `sha256` (deduplicação), status, motivo da falha,
  páginas ou registros, contagem de usos, validade opcional, ativo/inativo, exclusão.
- `ai_knowledge_revisions`: cada substituição cria uma revisão; o arquivo fica no Active Storage.
- `ai_knowledge_chunks`: trechos de texto e **linhas de planilha inteiras** (`data` com as colunas: produto,
  variação, preço, condição, unidade, disponibilidade, e a origem com aba e linha), `search_text` normalizado
  e coluna `tsvector` gerada pelo Postgres.
- **Relação com as versões**: a versão do agente fixa quais revisões usa. Um arquivo novo ou substituído entra
  no rascunho (testável no Laboratório) e só chega aos clientes quando o rascunho é publicado; até lá a revisão
  anterior continua respondendo e a tela diz isso. Desativar, excluir ou vencer a validade vale na hora, para
  qualquer versão: a busca filtra fontes ativas e não excluídas no momento da consulta.
- `ai_knowledge_conflicts`: divergências encontradas (planilha × catálogo, documento × documento) para o
  administrador decidir. Uma linha em conflito não alimenta preço nem disponibilidade até ser resolvida; se o
  cliente perguntar sobre ela, o agente passa para a equipe.

### 2.4 Memória (P1.4)

- A memória continua por contato (`ai_contact_memories`), compartilhada pelos agentes da mesma empresa, e o
  estado por conversa (`ai_conversation_states`). Nunca é cruzada entre empresas.
- **Sem associação por nome**: a memória é ligada ao `contact_id`. Canais diferentes só compartilham memória
  quando o contato é o mesmo — porque o EIXO já os uniu por telefone ou e-mail, ou porque alguém da equipe
  mesclou os contatos. Na mesclagem as memórias são combinadas (a informação confirmada mais recente vence).
- **Exclusão**: excluir uma informação apaga o valor e o histórico de correções dela, limpa os resumos e
  assuntos das conversas do contato que a contenham, e marca o dado como suprimido para que o nome do perfil
  do canal também não volte a ser usado. Fica só o registro de que houve exclusão (sem o valor).
- **Retenção**: prazo configurável por empresa (padrão 365 dias sem atualização); um job diário remove o que
  passou do prazo. Por contato, a opção "não guardar memória".
- Ver a memória: quem pode ver a conversa. Corrigir e excluir: administradores.

### 2.5 Lacunas, sugestões e testes (P1.4 e P1.5)

- `ai_knowledge_gaps`: pergunta sem resposta, **sem dados pessoais** (passa pelo `AiAgents::Redactor` e guarda no
  máximo 3 exemplos), agrupada com perguntas parecidas (trigramas do Postgres), contagem e última ocorrência.
  Responder uma lacuna cria uma pergunta frequente **no rascunho**. O agente nunca aprende sozinho com mensagens
  da equipe: conhecimento novo passa por aprovação.
- `ai_reply_suggestions`: no modo "Sugere", a resposta gerada fica pendente na conversa; o atendente edita,
  envia ou descarta. Uma mensagem nova do cliente ou resposta da equipe marca a sugestão como desatualizada.
  O texto editado passa de novo pelas verificações determinísticas (sem nova chamada ao modelo). A mensagem
  enviada registra o atendente como autor e a sugestão de origem.
- `ai_saved_tests`: cenários do Laboratório com expectativas verificáveis (deve citar a fonte X, não deve passar
  para a equipe, não deve conter emoji…).

### 2.6 Consumo e limite mensal (P1.5)

- Os números vêm de `ai_agent_runs` (já registra chamadas, tokens, latência, transferências, bloqueios e
  retentativas por agente, canal, provedor e modelo).
- Preço por modelo: tabela conhecida para os modelos comuns e campo para a empresa informar o preço do seu
  contrato. **Modelo sem preço conhecido aparece como "preço desconhecido", nunca como R$ 0,00**. Tudo é
  apresentado como estimativa; o valor cobrado é o da fatura do provedor.
- Limite mensal: antes de cada resposta é reservado o pior caso daquela execução (tentativas + regeneração ×
  tokens máximos). Gasto do mês + reservas das execuções em andamento + a nova reserva precisam caber no limite;
  isso cobre respostas simultâneas e retentativas. Ao atingir o limite, o agente para de chamar o provedor e
  passa as conversas para a equipe com uma nota; alertas em 80 % e 100 %.
- Os limites de segurança do P0 (por conversa e por empresa por dia, tetos fixos) continuam valendo.

## 3. Recuperação de conhecimento (P1.2)

- **Postgres apenas**: `tsvector` com dicionário `portuguese` (radicais: "bolos" → "bolo") sobre o texto já sem
  acentos, e `pg_trgm` (já instalado) para nomes parecidos, erros de digitação e códigos de produto. A gem
  `pg_search`, já no projeto, monta as consultas.
- Abreviações e sinônimos comuns de comércio (un/unidade, qtd/quantidade, pç/peça, cx/caixa…) por uma tabela
  pequena e revisável; a empresa pode acrescentar os seus.
- A pergunta é combinada com o assunto atual da conversa, para que perguntas de acompanhamento ("e o de
  chocolate?") encontrem a mesma linha.
- **Linhas inteiras**: uma linha de planilha é sempre recuperada e enviada como um bloco fechado, com o código
  de origem dela. O verificador confere o preço dito contra **aquela** linha, como já faz com o catálogo.
- O catálogo prevalece em preço e estoque quando for a fonte oficial; documentos complementam o que o
  catálogo não tem.
- Orçamento de tokens: no máximo 8 trechos por resposta, cortados pelo limite de entrada do agente.

## 4. Processamento de arquivos (P1.2)

| Tipo | Como é lido | Dependência |
|---|---|---|
| PDF | Texto por página. Sem texto extraível = "arquivo escaneado ou só com imagens: o EIXO não lê imagens; envie a versão com texto ou digite as informações" | gem `pdf-reader` (nova; ver abaixo) |
| DOCX | Parágrafos e tabelas de `word/document.xml`; tabelas viram linhas | `rubyzip` + `nokogiri` (já no projeto) |
| XLSX | Valores já calculados das células (`<v>`), cabeçalho na 1ª linha não vazia, várias abas | `rubyzip` + `nokogiri` |
| CSV | Detecta separador (`,` `;` tab) e codificação (UTF-8, Windows-1252) | `csv` (biblioteca padrão) |
| TXT, MD | Texto puro, codificação detectada | — |

- **Nada é executado**: macros (`.xlsm`/`.docm` são recusados pelo tipo real do arquivo), fórmulas (só o valor
  salvo é lido), scripts, links externos e objetos incorporados são ignorados. O texto dos documentos é tratado
  como informação, nunca como instrução, igual às mensagens do cliente.
- Limites: 10 MB por arquivo, 50 MB descompactados (proteção contra "zip bomb"), 2.000 entradas no zip,
  300 páginas, 5.000 linhas por aba, 200 mil caracteres extraídos por arquivo, 200 fontes por empresa.
- Tipo verificado pelo conteúdo (Marcel), não pela extensão. Arquivo idêntico (mesmo `sha256`) é reaproveitado.
- Processamento em job na fila `low`, um arquivo por empresa de cada vez, para não pesar na VPS.
- **Dependência nova `pdf-reader`**: não há leitor de PDF no projeto. A gem é Ruby puro (sem binário nativo nem
  serviço externo), licença MIT, mantida desde 2008 com lançamentos regulares e sem alertas de segurança abertos
  — será verificada de novo no momento de adicionar. A alternativa (`pdftotext` do Poppler) exigiria instalar
  pacotes na imagem Docker.

## 5. Laboratório (P1.4)

- Usa o mesmo `AiAgents::Pipeline` do atendimento real; só os efeitos externos são removidos (nada é enviado,
  transferido ou salvo na memória real).
- **Teste gratuito (sem IA)**: mostra o que o agente receberia — fontes encontradas, regras aplicadas, memória,
  tamanho estimado — e roda as verificações de testes salvos que não dependem do texto do modelo. Não chama o
  provedor.
- **Teste com a IA**: usa a chave da empresa; a tela mostra antes que vai consumir créditos e a estimativa.
  Nunca roda sozinho ao publicar.
- Nunca mostra o raciocínio do modelo, a chave ou o texto completo das instruções.

## 6. Permissões

- Configurar agentes, conhecimento, versões, limites e pausa: administradores (como hoje).
- Pausa geral: administradores.
- Ver memória do contato: quem tem acesso à conversa. Corrigir/excluir: administradores.
- Sugestões: qualquer atendente com acesso à conversa aprova, edita ou descarta.

## 7. Critérios de aceitação

### P1.0 — correções da beta.15
- Regressões com as saídas reais gravadas para N2, M4, M10 e os casos já corrigidos na beta.15; falham no código
  antigo e passam no novo.
- Afirmação de capacidade, medida, característica ou abrangência sem a fonte da entidade é barrada; a mesma
  afirmação escrita na descrição do produto passa.
- Padrão novo de nome: não pede o nome antes de responder; nunca pede duas vezes seguidas sem resposta.
- Emojis continuam filtrados pelo servidor, qualquer que seja o modelo.

### P1.1 — agentes, canais, versões
- Agentes atuais migram sem mudar comportamento (mesmos canais, mesmo horário, ligado/desligado).
- Um canal nunca fica com dois agentes; uma conversa nunca recebe resposta automática de dois agentes.
- Pausa geral impede qualquer chamada ao provedor em todos os agentes e canais, inclusive execuções já na fila.
- Modo "Desligado" não responde; modo "Sugere" não envia nada (a sugestão em si chega no P1.5).
- Rascunho não afeta atendimento real; publicar e restaurar funcionam como descrito; restaurar cria rascunho.
- Isolamento entre empresas e permissões cobertos por testes de API.
- A tela atual continua funcionando até a nova central (P1.3).
- Migração reversível e testada (aplicar, reverter, reaplicar).

### P1.2 — conhecimento
- Os seis formatos são lidos com os arquivos de teste (inclusive planilha com várias abas, células mescladas,
  fórmulas, linhas vazias e acentos; DOCX com tabela; PDF escaneado; CSV com `;` e Windows-1252).
- Arquivos maliciosos ou inválidos são recusados com motivo claro (macro, zip bomb, tipo falso, criptografado,
  grande demais) e nada é executado.
- Busca encontra: plurais, sem acento, abreviação, código de produto, nome com erro de digitação e pergunta
  de acompanhamento.
- Preço citado de uma linha é conferido contra aquela linha; misturar linhas é barrado.
- Conflito planilha × catálogo aparece para o administrador; fonte desativada, excluída ou substituída
  (publicada) deixa de ser usada na hora.

### P1.3 — nova central
- As seis seções e a configuração inicial em três passos, com os componentes e tokens do EIXO.
- Desktop, notebook, tablet e celular; tema claro e escuro; teclado; contraste AA (Playwright + axe).
- Um usuário sem conhecimento técnico configura um agente funcional sem abrir as opções avançadas.

### P1.4 — laboratório, atividade, memória, lacunas
- Laboratório com várias mensagens, rascunho × publicada, cliente fictício com/sem memória, reinício da
  memória do teste, fontes, regras, bloqueios, consumo; teste gratuito separado do pago.
- Memória do contato: ver, corrigir, excluir (sem reaparecer por outro caminho), retenção.
- Lacunas agrupadas, sem dados pessoais; responder vira FAQ no rascunho.

### P1.5 — aprovação humana, consumo, limites
- Sugestão na própria conversa: editar, enviar, descartar, desatualizada; autoria registrada.
- Consumo por empresa, agente, canal, provedor, modelo e período; preço desconhecido nunca vira zero.
- Limite mensal respeitado com respostas simultâneas e retentativas; comportamento previsível ao atingir.

## 8. Impacto esperado na VPS

- Consultas de busca limitadas por empresa, com índices GIN (`tsvector` e trigramas) e no máximo 8 trechos.
- Leitura de arquivos só em job, um por empresa por vez, com limites de tamanho; sem processo externo.
- Nenhum serviço novo no Swarm. Medição de memória do Sidekiq ao ler os arquivos de teste maiores antes de
  cada entrega.

## 9. Estado da implementação (P1.2 — base de conhecimento)

Registro do que foi entregue no P1.2, na branch `feat/agente-ia-p1`, com os testes que sustentam cada parte.
Escopo confirmado com o responsável: **back-end + API + tela mínima de validação**.

### Modelo de dados

- Migração `create_ai_knowledge_base`: `ai_knowledge_sources`, `ai_knowledge_revisions`, `ai_knowledge_chunks`
  e `ai_knowledge_conflicts`. Aplicada, revertida e reaplicada; o `db/schema.rb` volta igual.
- `ai_knowledge_chunks.tsv` é coluna gerada (guardada) pelo Postgres:
  `to_tsvector('portuguese', coalesce(search_text, ''))`. Fica em DSL (`t.virtual … stored: true`), sem SQL cru.
- `AiKnowledgeChunk` traz `pg_search_scope :full_text` (dicionário português, `prefix`, **`any_word`** — a
  pergunta traz palavras que o documento não tem; sem isso a busca por "vocês entregam?" não acha "entregamos")
  e `:similar` (trigramas, para código de produto e erro de digitação), `ABBREVIATIONS` e
  `normalize_for_search` (sem acento, minúsculo, abreviações expandidas).
- Fontes: `active`, `discarded_at`, `expires_at`, `status`, `use_count`; escopos `usable`/`live`; `record_use!`.

### Leitura de arquivos (`app/services/ai_agents/knowledge/`)

- `Security` decide o tipo pelo **conteúdo** (Marcel + rubyzip para OOXML), nunca pela extensão; recusa macro
  (docm/xlsm…), Office antigo (`.doc`/`.xls`/`.ppt`, com orientação de converter), zip bomb, arquivo grande e
  tipo desconhecido. Nada é executado e nenhum recurso externo é buscado.
- `Extractor` + leitores `Pdf`, `Docx`, `Xlsx`, `Csv`, `Text`. `Limits` fixa os tetos (10 MB por arquivo,
  50 MB descomprimido, 300 páginas, 9000 linhas, 60 colunas, 200 mil caracteres, 200 fontes/empresa).
- Planilha vira **linha inteira** (`data` com cabeçalhos, valores, aba e número da linha), sem achatar; CSV
  guarda o número de linha físico (`CSV#lineno`, não o índice do registro). PDF sem texto legível
  (digitalizado) falha com `scanned_pdf`; PDF com senha, com `encrypted_pdf`.
- Dependência nova: `pdf-reader ~> 2.16` (puro Ruby, com `afm`/`Ascii85`/`hashery`), no Gemfile com
  `require: false`.

### Processamento e busca

- `Ingestion` lê o arquivo no **job** `AiAgents::Knowledge::ProcessJob` (fila `low`), cria os trechos e roda o
  `ConflictDetector` (preço/estoque contra o catálogo). Devolve a revisão para o job fixá-la.
- `Retriever` (só Postgres): busca por empresa, no máximo 8 trechos, filtrando fontes vivas **na hora**
  (ativa, não excluída, não vencida, `ready`) e **nunca** trecho sob conflito aberto. Aceita `revision_ids`
  (as revisões fixadas pela versão) e, sem isso, usa a última revisão pronta de cada fonte.
- `Pin` mantém as revisões fixadas na **versão**: arquivo novo/substituído entra no rascunho (testável no
  Laboratório) e só chega aos clientes quando o rascunho é publicado; a revisão anterior continua respondendo
  até lá. Desativar, excluir ou vencer a validade vale na hora, para qualquer versão (filtro em tempo de
  consulta). O conjunto vive em `version.config['knowledge']['revision_ids']`; `AiAgents::Runtime` e
  `AiAgents::Versions` carregam/gravam esse conjunto.

### Integração com o agente (mesmo caminho para real e laboratório)

- `PromptBuilder` passa a aceitar `documents:`; cada trecho vira uma fonte `[K…]` com `kind: 'document'`
  (texto da empresa, **não** catálogo), com o texto da linha já montado (aba, linha, colunas).
- `ContextBuilder` chama o `Retriever` com a pergunta do cliente e as revisões fixadas; o Laboratório
  (`Sandbox`) e o atendimento real (`ConversationResponder`) passam pelo mesmo `ContextBuilder`.
- `Guard::SOURCE_TAG` passa a remover também `[K…]` da resposta. Preço de documento para produto **do catálogo**
  continua barrado (o catálogo prevalece; o conflito não é resolvido em silêncio).

### API e tela

- Rotas sob o agente: `knowledge_sources` (`index`, `create`, `show`, `update`, `destroy`) e
  `member post :reprocess`; política reaproveita `AiAgentPolicy` (só administradores).
- `KnowledgeSourcesController`: aceita arquivo (lê em job, fixa no rascunho) ou texto digitado (pronto na
  hora); renomear/ligar/desligar/validade; substituir arquivo (nova revisão); ler de novo; excluir (soft).
  Motivos de recusa traduzidos em `config/locales/ai_agents.{en,pt_BR}.yml` (`ai_agents.knowledge.failure.*`).
- Tela mínima: componente `KnowledgeBase.vue` dentro do passo "Ensine o agente sobre a sua empresa" da tela do
  agente, com os componentes que já existem (`Button`, `Switch`, `TextArea`), sem gradientes, sombras ou cards
  empilhados (identidade do DESIGN.md/Attio). Textos em `AI_AGENT.KNOWLEDGE` (`en` e `pt_BR`).

### Testes (todos passando)

- `spec/services/ai_agents/knowledge/`: `extractor_spec` (17), `ingestion_spec` (6), `retriever_spec` (10),
  `pin_spec` (4). `spec/services/ai_agents/context_builder_spec.rb` (4) cobre a ponta a ponta com o Guard.
- `spec/controllers/api/v1/accounts/ai_agents/knowledge_sources_controller_spec.rb` (12).
- Suíte de IA: 217 exemplos, 0 falhas (inclui os 386-escalando de P1.0/P1.1, sem regressão).
- Front: `pnpm exec vitest run` na pasta `settings/aiAgent` (14 testes). RuboCop limpo nos arquivos novos
  (o `Layout/EndOfLine` que aparece no Windows é CRLF do checkout, não do código).

### Como validar (ambiente do projeto)

- Migração: `bundle exec rails db:migrate` / `db:rollback STEP=1`.
- Específicos: `bundle exec rspec spec/services/ai_agents/knowledge spec/controllers/api/v1/accounts/ai_agents/knowledge_sources_controller_spec.rb`.
- Não avançar para P1.3+ sem antes fechar o P1.2 (a tela ampla, laboratório e consumo são P1.3/P1.4).

## 10. Estado da implementação (P1.3 — central do agente)

Central nova do agente, para administradores, em seis seções (Visão geral, Comportamento, Conhecimento,
Canais e consumo, Laboratório, Atividade). Consome o **back-end que já existe** (P1.0–P1.2): rascunho,
versões, publicação, pausa de emergência, canais, conhecimento. Nada novo de serviço pago, nada de IA
fictícia.

### Rota e convivência com a tela antiga

- Rota nova `settings_ai_agent_central` (caminho `accounts/:accountId/ai-agent`), registrada como página
  de módulo (`ModulePageLayout`, largura cheia como o CRM), **fora** do `SettingsWrapper` (que limita a
  `max-w-5xl`). A tela antiga (`settings_ai_agent`, `Index.vue`) segue intacta em
  `/settings/ai-agent`, para comparação e rollback. O item da barra lateral aponta para a central nova.

### Separação rascunho × publicado

- `PublishBar` mostra, o tempo todo, se há rascunho e o que muda em relação ao que está no ar
  (`VersionDiff`); o cliente **nunca** usa rascunho. Publicar exige revisão (`PublishReview`) e nota
  opcional; descartar apaga o rascunho.
- O Laboratório testa o **rascunho** (ou a versão publicada) pelo mesmo `ContextBuilder` do atendimento
  real, com `version: 'draft'` e `ai_agent_id`.
- Pausa de emergência (conta) e desligar o agente continuam imediatos, na Visão geral e em Canais.

### Componentes novos

- `Central.vue` (casca com `VerticalTabs`), `AgentSwitcher`, `PublishBar`, `PublishReview`,
  `SegmentedControl` (equivalente acessível a radio group, com `role="radio"`), `KnowledgeStatus`
  (explica falha pelo código guardado), `KnowledgePreviewPanel` (prévia só em texto simples, linhas
  estruturadas), `Onboarding` (três passos).
- Seções em `sections/`: `Overview`, `Behavior`, `Knowledge`, `Channels`, `Lab`, `Activity`.

### Conhecimento na central

- Tabela completa com todos os estados (aguardando, processando, disponível, com conflito, falha,
  expirado, desativado), motivo da falha explicado (PDF digitalizado, macro, Office antigo, etc.),
  upload múltiplo e arrastar-e-soltar, prévia estruturada de planilha, e resolução de conflito com
  efeito real.
- API nova: `GET knowledge_sources/:id/content` (trechos com a estrutura), `GET :id/conflicts`,
  `PATCH knowledge_conflicts/:id/resolve`. Política reaproveita `AiAgentPolicy` (só administradores) e a
  empresa é sempre filtrada — nada de outro cliente.

### Onboarding (3 passos)

- Identidade → Conhecimento → Conexão e teste. Salvo **sempre como rascunho** (`enabled: false`), sem
  ligar o agente sozinho; permite salvar sem provedor/canal; o texto digitado vira fonte do agente novo.

### Testes (todos passando)

- Front: `pnpm exec vitest run app/javascript/dashboard/routes/dashboard/settings/aiAgent
  app/javascript/dashboard/stores/specs/aiAgents.spec.js` — 51 testes em 9 arquivos. Inclui `Onboarding`
  (garante que não liga sozinho e salva sem canal, e agora que pede `draft: true`), `PublishBar` (cópia de
  rascunho sem/publicado e a resposta atrasada ignorada), `KnowledgeStatus`, `SegmentedControl`,
  `AgentSwitcher` e o store (rascunho, publicação, versões, canais, pausa).
- Back: `spec/controllers/api/v1/accounts/ai_agents_controller_spec.rb` (18 exemplos, inclui o create padrão
  publicado e o create com `draft: true`), `spec/services/ai_agents` e `spec/models/ai_agent*` (186
  exemplos), além de `knowledge_sources_controller_spec.rb` (content, conflicts, resolve, isolamento entre
  empresas). Sem falhas.

### Como validar (central)

- Front específico: `pnpm exec vitest run app/javascript/dashboard/routes/dashboard/settings/aiAgent`.
- Visual: abrir `/ai-agent` nos seis itens, em claro/escuro e nas larguras 320/390/768/1024/1440/1920 px.

### Validação visual (Playwright) e correções

- Percorridas as seis seções em claro e escuro e nas larguras 320/390/768/1024/1440/1920 px, com agente
  publicado e com agente só em rascunho. Sem estouro horizontal em nenhuma largura (a barra de abas rola
  na horizontal quando não cabe); foco de teclado visível nas abas; modais e estados de carregamento,
  vazio e erro conferidos.
- Dois defeitos achados na validação e corrigidos no commit `38154b6623`:
  - `create` de agente criava a primeira versão **publicada**, então o onboarding nascia "em uso". Agora
    o `create` aceita `draft: true` (usado pelo onboarding) e mantém a primeira versão como rascunho, sem
    mudar a tela beta.15 (`Index.vue`), que segue criando já em uso.
  - `Central.vue` não carregava as inboxes (é página de módulo, fora do `SettingsWrapper`), então mostrava
    "Conecte um canal" mesmo havendo canais; agora busca as inboxes por conta própria.
- Ajuste de apresentação: a `PublishBar` ganhou estado de carregamento ("Verificando o que os clientes
  veem…") e cópia própria para rascunho **sem** versão publicada ("{count} alteração(ões) no rascunho. O
  agente ainda não responde aos clientes."), em vez de dizer que os clientes veem a versão publicada.
- Correções adicionais do commit `34e20364b6`:
  - Trocar de agente disparava duas buscas do rascunho (montagem + `watch`); a resposta mais lenta podia
    chegar por último e mostrar a versão publicada de **outro** agente. Agora só a resposta do agente
    selecionado por último escreve o estado (token de requisição na `PublishBar`); coberto por
    `PublishBar.spec.js` (inclui o caso da resposta atrasada que deve ser ignorada).
  - Os botões de ação da `PublishBar` quebravam linha em telas estreitas: em 320 px, "Publicar" vazava 7 px
    da borda. Agora quebram para a segunda linha.
  - Rótulo do provedor `custom` estava em português no catálogo do back-end ("Outro (compatível com
    OpenAI)"); virou "Other (OpenAI-compatible)", que era o único texto fora do inglês na tela em inglês.





## 11. Continuidade da P1.4

A retomada começou em `ccbb345eac`, com árvore limpa e os quatro commits da P1.3 presentes.
O GitHub retornou `15dee1d5cd` para `feat/agente-ia-p1`, 13 commits atrás da cópia local na retomada.
A base comum com a release beta.15 é `0c698057b3`. O commit `4d5febea5b` de contexto comercial
está na main e seu histórico permanece fora do P1. O repositório documenta `app.eixocrm.cv`
como endereço de produção. A versão em execução não foi verificada na VPS.

A revisão da P1.3 encontrou três regressões funcionais. O PATCH legado podia publicar alterações
pendentes e era usado pelo interruptor de ativação com o formulário completo. A confirmação de
publicação não identificava o rascunho revisado. A busca confundia uma lista vazia de revisões
publicadas com ausência de versionamento, e o processamento de uma nova fonte partia dos pins
publicados em vez dos pins já presentes no rascunho.

A rota antiga agora oferece uma consulta com link para a central. A criação inicia desativada
com rascunho, PATCH trata configuração operacional e a publicação exige a revisão exibida no
diálogo. Alterações e descarte na central verificam a revisão. A busca preserva o significado de
uma lista vazia e cada inclusão de fonte parte do rascunho sob a trava do agente.

A execução local da P1.4 deve usar respostas gravadas ou simuladas. Os contêineres locais
`p13-rails`, `p13-pg` e `p13-redis` existem. O aplicativo deve ser testado com conta fictícia.


## 12. Arquitetura da P1.4

| Fluxo | Implementação | Limites principais |
|---|---|---|
| Laboratório | `LabTurn`, `ReplayCompletion`, `ContextBuilder`, `Pipeline` e Guard. O seletor lê rascunho, versão publicada ou versão anterior do próprio agente. | Até 30 mensagens por turno e 3 gravações. As chamadas exibidas são simulações. Tokens faturados e latência de provedor ficam indisponíveis. |
| Cenários | `AiLabScenario` guarda entrada fictícia e critérios. `ScenarioReplay` repete o mesmo roteiro e guarda os resultados em `AiLabExecution`. | Até 8 turnos, 2 versões por execução e 20 execuções por cenário. A avaliação qualitativa permanece com o administrador. |
| Memória | Fatos por ID do contato na empresa, estado por conversa, revisão administrativa e integração nos painéis de contato. | Histórico de correções limitado a 3 valores. Retenção configurável de 30 a 730 dias de inatividade e padrão de 365 dias. |
| Atividade | Consulta paginada sobre `AiAgentRun`, com versão e evidência estruturada, e uma avaliação por usuário e execução. O histórico de publicação continua em `AiAgentVersion`. | Páginas de 25 execuções, filtros com período de até 90 dias e retenção de 90 dias. |
| Lacunas | Classificação de transferências por falta de conhecimento, com evidência do Guard ou indicação explícita do modelo. A FAQ é salva no mesmo rascunho utilizado pelo Comportamento. | Agrupamento por pergunta normalizada exata, motivo, empresa e agente. Até 3 referências para conversas existentes. |

O replay usa respostas gravadas ou uma resposta de exemplo em processo. A chamada legada ao
provedor real requer confirmação explícita via API e a central usa o replay. A execução não
registra conversas reais, chamadas faturáveis ou memória de clientes.

O diagnóstico registra trechos recuperados e citações declaradas em respostas aceitas. A origem
de um documento usa sua revisão e página ou linha. Os registros trazem códigos, metadados e
chaves de memória, sem guardar prompt ou a resposta rejeitada. Para a dúvida, a lista guarda o
motivo e o produto conhecido. Os exemplos mostram referências às conversas da conta.
Para consultar a mensagem original, o administrador abre a conversa pelas permissões do CRM.

A exclusão de um fato mantém uma marca de supressão sem o valor nem as correções anteriores.
O corte de contexto exclui mensagens anteriores da recuperação pelo agente, e os estados
derivados do contato são removidos. Uma resposta em geração com o contexto anterior é descartada
antes do envio. O histórico original do CRM continua sujeito à sua própria política.
Contatos explicitamente mesclados pelo CRM consolidam memória, com prioridade para supressões e
informações confirmadas. Atendentes com acesso à conversa veem fatos com origem nessa conversa.
Administradores podem ver e gerenciar a memória no contato.

As lacunas passam a exibir FAQ em rascunho ou FAQ publicada pela correspondência com o conteúdo
de cada versão. Uma FAQ publicada continua sujeita à revisão de eficácia. Variações lexicais
mais amplas, avaliação com provedor real sob confirmação explícita, sugestões editáveis,
orçamento mensal e o refinamento operacional ficam para etapas posteriores.


### Contratos da central

- Em `/api/v1/accounts/:account_id/ai_agents/:ai_agent_id`, `POST /lab` recebe
  `version` (`draft`, `published` ou o ID de uma versão histórica) e `simulation`
  com `messages`, memória fictícia opcional e respostas gravadas opcionais.
- `/scenarios` salva o roteiro e `POST /scenarios/:id/run` executa uma ou duas versões
  solicitadas. O histórico consulta uma execução por vez.
- `GET /runs` e `GET /gaps` leem páginas pelo cursor `before`. O detalhe da execução
  contém a referência da conversa na conta e as avaliações permitidas.
- `/conversations/:display_id/ai_memory` resolve a memória pelo contato vinculado.
  `/contacts/:contact_id/ai_memory` dá acesso direto ao administrador da conta.

### Verificações locais

- Três migrações aplicadas em `eixo_p14_spec`, PostgreSQL 16. RSpec do agente, APIs,
  memória e lacunas executado em Ruby 3.4.13, com **251 exemplos e 0 falhas**.
- Identificação, mesclagem e agendamento existentes passaram com **38 exemplos**. Retenção e
  supressão após mesclagem passaram com **6 exemplos** em modo Community Edition.
- Vitest da central e store, com **54 testes passando**. ESLint sem erros nos arquivos
  alterados e RuboCop sem infrações em 62 arquivos afetados.
- O build do Vite concluiu em Docker. A central carrega o agente antes de depender de
  canais ou configurações e monta as seções quando são abertas.
- O plano de atividade foi medido com 24 mil registros fictícios, 4.800 do agente
  consultado. Para a primeira página filtrada por provedor e resultado, o PostgreSQL leu
  78 entradas do índice por empresa, agente e ID e retornou 26 linhas em 0,178 ms.
  A medição é local, com buffers quentes, e não representa a capacidade da VPS.
- A rodada inicial de RSpec na cópia antiga interrompeu parte da validação por divergência
  entre código e schema local. A rodada acima usou o banco isolado com as três migrações.

- Os arquivos de migração gerados pelo Rails são
  `20261219142520_create_ai_lab_scenarios.rb`,
  `20261219142901_add_memory_controls_and_run_feedback.rb` e
  `20261219143259_create_ai_knowledge_gaps.rb`. A migração em tabelas existentes usa
  criação de índices concorrente no PostgreSQL.
- Os controles da P1.4 ficam no painel da conta. As APIs de Laboratório, cenários,
  atividade, avaliação, lacunas e edição de memória exigem o papel de administrador.

## 13. Retomada e validação independente da P1.4

O [registro de continuidade](AGENTE_IA_P1_VALIDACAO.md) reúne as verificações desta
sessão, as evidências do navegador, o ensaio de rollback e os critérios em aberto.
A implementação está disponível para validação local com replay e dados fictícios.
A implementação da P1.5 foi autorizada na sequência da retomada. O
[registro da P1.5](AGENTE_IA_P1_5.md) acompanha o trabalho, o aceite
integrado, o ensaio de rollback e a preparação da beta.16.

A retomada validou o copiloto, o orçamento e o Laboratório com dados fictícios.
O registro da P1.5 contém os resultados por subfase, a auditoria do navegador e
os critérios em aberto para o aceite integrado.

A [homologação técnica](AGENTE_IA_P1_HOMOLOGACAO.md) registra ensaios sob carga,
teclado e zoom, o retorno controlado da imagem da beta.15 e as condições ainda
em aberto, incluindo a retomada das travas, do desempenho e da acessibilidade.
A [matriz de validação com modelo real](AGENTE_IA_P1_VALIDACAO_REAL.md)
registra a rodada autorizada de 19/12/2026, o consumo conciliado e os critérios
ainda pendentes para o aceite da beta.16.

O [fechamento de aceite da beta.16](AGENTE_IA_P1_HOMOLOGACAO.md#fechamento-de-aceite-da-beta16)
registra a comparação da fila, o anúncio acessível e o roteiro de teste
assistivo. A rodada real dirigida concluiu estoque, fallback em pt-BR e
retirada de fonte com sugestão pronta.

O [encerramento técnico e a matriz de capacidade](AGENTE_IA_P1_CAPACIDADE.md)
registram a equivalência da busca com o vetor armazenado e os resultados
das cargas. A rajada de 120 turnos por modo ultrapassou a meta de p95 de
15 s nos dois modos. A carga distribuída acompanhou 4 entradas/s por cerca
de um minuto. Em 19/12/2026, foi aprovada a revisão do critério de desempenho
para a beta.16 como piloto controlado. Os limites provisórios são de um
tenant, cinco threads, até 3 turnos/s somados e rajadas de até 10 por modo,
com drenagem da fila entre elas. Os ensaios locais fundamentam o limite do
piloto. A capacidade da VPS segue sem comprovação e a meta original fica
como referência para evoluções futuras.

Para continuidade, colher os pareceres independentes de dois revisores
com o [formulário cego preenchível](AGENTE_IA_P1_FORMULARIO_CEGO.html) e
verificar entendimento, teclado e fala com o
[roteiro de teclado e Narrador](AGENTE_IA_P1_ROTEIRO_COPILOTO.md).
Em 19/12/2026, o responsável autorizou a publicação do piloto após as
verificações técnicas de segurança e recuperação. As avaliações humanas
seguem pendentes e foram dispensadas como condição deste piloto.

O [registro da publicação da beta.16](BETA_16_PUBLICACAO_CONTROLADA.md#resultado-em-19122026)
documenta a versão instalada, o backup, as migrações, o smoke, o retorno
e o acompanhamento em 24 h e 72 h. O ciclo de desenvolvimento do P1 está
encerrado e o agente entra em manutenção. A IA permanece pausada e o CRM
está disponível para atendimento humano.

## Continuidade comercial

A integração local da beta.16 e as verificações do CRM estão na
[`feat/continuidade-comercial-f2`](FASE_2_CONTINUIDADE_COMERCIAL.md).
A validação do Agente de IA nesta branch usa respostas fictícias e gravadas.

A base da Fase 2 estava na `main` em `0aff18c36e`. O commit `4d5febea5b`
implementa as APIs de contexto comercial do contato, histórico unificado
e referências de proposta e Pix por mensagem, além do cálculo do próximo
passo, resumo de pagamentos e eventos de atualização. `a8117b67fa` e
`bbbfb4ade0` completam os ajustes dos testes, incluindo o histórico oculto
sem colisão de IDs. Esse trabalho reutiliza o schema comercial da beta.15
e não acrescenta migrações. A simulação da fusão de `main` com a tag da
beta.16 terminou sem conflitos textuais. A validação em execução fica para
a integração, em branch comercial própria, após estabilização da beta.16.

1. Integrar o P1 publicado a partir da `main` e rodar as migrações da
   beta.16 em base de teste. Verificar os contratos de contexto, histórico,
   referências de mensagem e eventos com os specs existentes de contexto
   comercial, próximo passo, resumo de pagamento e webhooks Pix.
2. Ligar as APIs ao atendimento e à ficha do contato. Reutilizar
   `ContactPanel`, `DealPreviewPanel`, `CommercialTab` e `TimelineTab` para
   mostrar negociação vinculada, histórico e próximo passo. Atualizar as
   referências de proposta e Pix na conversa quando o estado mudar.
3. Completar a navegação entre negociação, proposta, aceite e Pix com
   o formulário e o indicador de estado de propostas, `PixChargeForm` e
   a tela de detalhe da cobrança. Manter estados distintos para proposta,
   pagamento e lançamento. Quando o webhook confirmar o pagamento, usar
   `Finance::RecordPixIncome` e abrir o lançamento exato, com regularização
   habilitada conforme a permissão existente.
4. Validar o percurso inteiro com aceite, confirmação Pix simulada e
   webhook repetido. Cobrir administrador, operador, restrição de
   negociações próprias, vínculo indireto por proposta, acesso a caixas,
   módulos desligados e isolamento por conta. Validar pendência e
   regularização de lançamento, incluindo pagamento anterior à
   configuração da conta financeira. Exercitar teclado e os estados
   carregando, vazio e erro antes de publicar a jornada.

As decisões de produto e a composição visual estão em
[Produto](PRODUTO.md), [Arquitetura do CRM](CRM_PIPELINE_ARCHITECTURE.md)
e [Design](../DESIGN.md).
