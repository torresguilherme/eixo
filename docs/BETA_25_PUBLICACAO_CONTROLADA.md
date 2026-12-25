# Beta.25 — publicação controlada

A versão `0.8.0-beta.25` está em produção desde 25/12/2026, às 4h26 (horário de Brasília), em
<https://app.eixocrm.cv>. Antes rodava a `0.8.0-beta.21`. A criptografia das credenciais está **desligada** e a IA
continua em pausa.

| Item | Valor |
|---|---|
| Revisão | `b0744f152f9f64fba565c04aed9ea53f6ad0f44c` (merge do PR #69; o código é o do PR #68) |
| Tag | `v0.8.0-beta.25`, pré-release |
| Índice OCI | `sha256:13dabcac878db50169c65242ef54b1d36cf290adc6b0153ae33f432d76f844b1` |
| Imagem amd64 (em produção) | `sha256:b2afb3a50ed89e4da31df472aba8444ae9599e09b13337949bb9530c93325b9b` |
| Imagem arm64 | `sha256:19d1bdce9624e20ddb87a66918eb3556ad014f0dfff3bb06c8c9f32610dbf044` |
| Workflow das imagens | Publish Docker image, execução 51696797877 |
| Migração | uma: `20261224201327`. Cria quatro tabelas; 283 no total |
| Rollback | imagem `eixo-rollback:0.8.0-beta.21`, **mantendo o banco** |
| Backup | `/opt/eixo-app/backups/beta25-20261225-041942` |

Não inclui código dos PRs #63, #65 e #66 (betas 22 a 24).

## O que muda para quem já usa

- As telas de canal mostram as credenciais mascaradas.
- O canal de WhatsApp pausa campanhas e automações depois de cinco falhas seguidas do próprio canal.
- Links de confirmação de e-mail valem três dias. Os antigos pedem um novo.
- Respostas da API de caixas de entrada trazem credenciais mascaradas. Integração que lia a chave por ali
  precisa guardá-la do seu lado.

## Como foi

1. **CI** verde no PR #69 e na `main`. Os três roteiros comerciais do Playwright que estavam pendentes passaram contra a
   imagem de produção: 11 testes.
2. **Backup** do banco, dos anexos, das configurações e do banco da Evolution. O do EIXO foi restaurado num Postgres
   isolado, com contagens, valores e credenciais iguais e os 6 anexos conferidos por checksum. Do banco da Evolution, só
   se conferiu que a cópia é legível.
3. **Ensaio na cópia:** migração em 18 s. A beta.21 e a beta.25 leram as mesmas credenciais, e os testes de fumaça das
   duas passaram no banco atualizado.
4. **Corte:** Sidekiq drenado, migração uma única vez com a beta.21 no ar, web e depois worker trocados, teste de fumaça
   em transação desfeita. Contagens, valores e credenciais iguais.
5. **Conferência à parte:** revisão certa nos dois serviços, sem reinício nem erro nos registros, filas, *retry* e *dead*
   em 0. Dos 43 serviços da VPS, só os dois do EIXO mudaram; n8n intacto.

| Verificação | Resultado |
|---|---|
| WhatsApp (QR Code) | Conectado; credencial inalterada e mascarada na API |
| Instagram | Token aceito pela Meta numa leitura simples |
| Dados reais, só leitura | 31 consultas de atendimento, CRM, financeiro, Salesbot, IA e configurações: todas 200 |
| Telas públicas | Entrar, recuperar senha e link inválido, em 390 e 1440 px, sem erro |
| Cadastro | Fechado, como antes; o endereço leva para a entrada |
| Integrações externas | Nenhum webhook nem robô cadastrado. Só existe o token da própria conta de administração |
| Dados de teste | Nenhum ficou no banco |
| Memória | 2,6 GB disponíveis; Rails e Sidekiq com cerca de 440 MB, de 1 GB cada |

**Não verificado:** as telas internas com uma pessoa logada, porque não havia sessão aberta; envio de mensagem real;
entrega de e-mail. **A produção não tem servidor de e-mail configurado**, então recuperação de senha, confirmação e
avisos de pausa não chegam a ninguém. Isso já era assim antes desta versão.

## Etapa 2: criptografar

Ainda não autorizada. Siga o [checklist](BETA_25_ETAPA_2_CRIPTOGRAFIA.md).

## Se algo falhar

| Momento | O que fazer |
|---|---|
| Migração para no meio | A beta.21 continua atendendo. Corrigir a causa e repetir |
| Depois da troca, criptografia desligada | Voltar só a imagem. As tabelas novas ficam e são ignoradas |
| Depois de ativar a criptografia | `./deploy/app/atualizar.sh --voltar`. Ele abre as credenciais antes de trocar a imagem |
| Chaves perdidas | As credenciais cifradas não voltam. Restaurar as chaves do cofre ou reconectar os canais |

**Não trocar a imagem à mão depois de ativar a criptografia**: a beta.21 leria valores cifrados.

## O que foi provado no laboratório

Imagem oficial da beta.21 (`sha256:96aa0e0a…`), imagem candidata, rede sem internet e 25 credenciais
fictícias de duas empresas. Dois cenários: instalação sem chaves e com chaves já definidas.

| Teste | Resultado |
|---|---|
| Atualizar com a opção desligada | As 25 credenciais lidas iguais |
| Voltar à beta.21 em seguida, no mesmo banco | Lidas iguais |
| Cifrar | Lidas iguais. Nenhuma em texto no `pg_dump` |
| Restaurar o backup cifrado | Com as chaves, igual. Com outra chave, erro, sem devolver o texto cifrado |
| Trocar a chave e retirar a antiga | Lidas iguais |
| Beta.21 sem abrir antes | 19 das 25 ilegíveis: confirma que o passo é obrigatório |
| Abrir e voltar à beta.21 | Lidas iguais |
| Script da VPS, com `ssh` e `docker` simulados | Ordem certa, chaves preservadas ao repetir, `--voltar` abre antes de trocar |
| Imagem em modo de produção | Acesso completo com e-mail local. Limites de tentativa respondem 429 |
| Credenciais em logs, Redis e eventos | Nenhuma |
| Outra empresa | Sem acesso às caixas nem à lista |
