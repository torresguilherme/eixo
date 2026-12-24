# Manutenção de 24/12/2026

Limpeza do Docker, informações públicas e novo encerramento de publicações. O CRM em produção não
foi alterado: segue na 0.8.0-beta.21, com a IA desligada.

## Espaço

| | Antes | Depois | Recuperado |
|---|---|---|---|
| VPS, disco usado | 44% | 36% | cerca de 22,9 GiB |
| Docker local, contêineres | 19,69 GB | 17,71 GB | cerca de 2 GB |
| Docker local, cache | 6,52 GB | 0 | 6,52 GB |

No computador, o espaço voltou para dentro do Docker. O arquivo do disco virtual (77,6 GB) só
encolhe se for compactado com o Docker parado.

**Removidos na VPS:** 9 contêineres encerrados do EIXO, imagens das betas 2 a 15, cópias de rollback
das betas 16 a 19 e 1,57 GB de cache com mais de 14 dias. Todas as imagens foram antes conferidas
como disponíveis no GHCR.

**Removidos no computador:** os contêineres de teste `eixo-f5-lock`, `eixo-f5-deps` e
`eixo-b18-static` e o cache de build.

**Preservados:** todos os volumes, bancos e backups, a beta.21, o rollback para a beta.20, as imagens
0.5.0 a 0.7.0 (não existem mais no GHCR), os laboratórios e os demais sistemas da VPS.

## Saúde da VPS

- Nenhum serviço do EIXO reiniciou sozinho e não houve falta de memória em 14 dias.
- **Swap cheia, mas parada.** São páginas de processos no ar há dois meses e sem uso. Não há leitura
  nem escrita nela, a pressão de memória é zero e sobram cerca de 2 GB de RAM.
- **Registros sem limite.** O EIXO já limita os seus. Outros sistemas não: são cerca de 11 GB de
  registros de contêineres, a maior parte do Supabase, mais 4 GB do sistema.

## Pendências que precisam de autorização

- Remover contêineres encerrados e registros antigos de outros sistemas.
- Definir limite de registros para toda a VPS. Vale só para contêineres novos e reinicia o Docker.
- Compactar o disco virtual do Docker local e remover volumes soltos.
