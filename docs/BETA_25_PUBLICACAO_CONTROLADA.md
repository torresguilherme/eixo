# Beta.25 — plano de publicação

**Situação verificada em 26/12/2026.** A API pública informa `0.8.0-beta.25`. A tag e a imagem
estão disponíveis. A release e a conferência final de site e README seguem pendentes.
O plano abaixo preserva os passos do corte da beta.25. [Registro do deploy](https://github.com/torresguilherme/eixo/pull/70).

| Item | Valor |
|---|---|
| Versão | `0.8.0-beta.25`, pré-release |
| Base | PR #68, sobre a `main`. Sem código dos PRs #63, #65 e #66 (betas 22 a 24) |
| Migração | uma: `20261224201327`. Cria quatro tabelas e não altera nenhuma existente |
| Rollback | imagem da `0.8.0-beta.21`, **mantendo o banco** |
| Criptografia | desligada no deploy. Ativação em etapa própria |

## O que muda para quem já usa

- As telas de canal mostram as credenciais mascaradas.
- O canal de WhatsApp pausa campanhas e automações depois de cinco falhas seguidas do próprio canal.
- Links de confirmação de e-mail valem três dias. Os antigos pedem um novo.
- Respostas da API de caixas de entrada trazem credenciais mascaradas. Integração que lia a chave por ali
  precisa guardá-la do seu lado.

## Etapa 1: publicar

1. `main` com a CI verde. Datar o CHANGELOG, criar a tag `v0.8.0-beta.25` e conferir a imagem no GHCR.
2. **Pré-voo**, só leitura: serviços, filas, disco, memória, SMTP e agente de IA pausado. Marcar a imagem atual
   como `eixo-rollback:0.8.0-beta.21`.
3. **Backup** do banco e dos anexos, com restauração testada num Postgres isolado.
4. **Ensaio** da migração nessa cópia, nunca na produção.
5. **Migrar** com a beta.21 ainda no ar, com `lock_timeout` de 5 s, e conferir `schema_migrations`.
6. **Trocar a imagem** do Rails, esperar a saúde, depois a do Sidekiq.
7. **Conferir:** `/api`, entrar, recuperar senha, aba **Conexão e envios**, filas em zero, contagens iguais,
   IA pausada e n8n intacto.
8. `./deploy/encerrar-publicacao.sh` e, depois, a página do guia no site.

## Etapa 2: criptografar

Alguns dias depois, com a versão estável:

1. `./deploy/app/criptografar.sh --situacao`
2. `./deploy/app/criptografar.sh`. Ele faz backup, cria as chaves, cifra e confere se restou algo em texto.
3. `./deploy/app/criptografar.sh --copiar-chaves chaves-eixo.txt`, para um cofre de senhas.
4. Enviar uma mensagem de teste por canal, com autorização.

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
