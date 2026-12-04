# Rodada 31 — Expurgo de blobs sem arquivo (ActiveStorage)

**Data:** 2026-12-04 · **Ambiente:** `eixoot_modtest-rails-1`
(`RAILS_ENV=development` para a limpeza, `RAILS_ENV=test` para a suíte).

Fecha a pendência operacional que causava **500 na lista de Empresas**: havia um
`ActiveStorage::Blob` cujo arquivo não existia mais no serviço de storage, e o
`Company#avatar_url` estourava ao tentar processar a variante da imagem.

## Diagnóstico

- `ActiveStorage::Blob` id `1` (`filename=favicons`, serviço `local`, **1 anexo**
  em `Company`) com o arquivo ausente no disco. `unattached=0`.
- `Avatarable#avatar_url` chama `avatar.representation(...)`; quando o arquivo de
  origem não existe, o Active Storage levanta erro e a página responde 500.

## Solução

- **`lib/active_storage/missing_file_purger.rb`** (`ActiveStorage::MissingFilePurger`):
  percorre os blobs, testa `blob.service.exist?(blob.key)` e purga os que estão
  sem arquivo. Blobs **com** anexos são purgados pelos próprios anexos
  (`blob.attachments.each(&:purge)`), porque o `before_destroy` do blob recusa
  apagar um blob ainda referenciado — e o `Attachment#purge` remove o anexo e
  depois o blob. Um erro por blob não interrompe o restante.
- **`lib/tasks/storage_cleanup.rake`** (`storage:purge_missing_files`, no mesmo
  namespace de `storage:migrate`): executa a limpeza em `:environment`. Aceita
  `DRY_RUN=true` para listar sem apagar.
- **Regressão** em `spec/lib/active_storage/missing_file_purger_spec.rb`: purga
  blob anexado sem arquivo, preserva blob saudável, purga blob sem anexo e não
  apaga nada em `dry_run`.

## Validação

- **RuboCop:** 3 arquivos, **0 ofensas**.
- **RSpec:** `missing_file_purger_spec` → **4 exemplos, 0 falhas**.
- **Tarefa (dev):** `DRY_RUN=true` listou `blob 1 (favicons)`; a execução real
  purgou o blob — `12 → 11 blobs`, `0` falhas.
- **Pós-limpeza:** `missing_after=0` e `Company#avatar_url` responde sem erro para
  todas as 6 empresas (`avatar_url_errors=[]`), eliminando a origem do 500.

## Uso

```bash
# Listar sem apagar
DRY_RUN=true bundle exec rake storage:purge_missing_files
# Expurgar
bundle exec rake storage:purge_missing_files
```
