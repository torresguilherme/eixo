# Encerramento e autorização de publicação da beta.26

A revisão executável final é `9463951439141463799269f5bc98ec8ebfce4859`, imagem local
`eixo-b26-audit:9463951439`. A revisão `5a9e35c453` fornece as evidências reaproveitadas
de migração, rollback e jornadas sem mudanças de comportamento.
A ordem de decisão é publicação técnica, divulgação institucional e, por último, operação com
empresas. O [relatório de continuidade](../FECHAMENTO_PRONTIDAO_COMERCIAL_BETA_26.md) mantém as
evidências por revisão, as falhas originais do RSpec e os retestes.

## Linear e PR

**Título do ticket** — EIXO CRM | Fechar prontidão comercial e publicação segura da beta.26

**Descrição do ticket** — Consolidar as correções de consultas financeiras e logs Pix, acesso,
recuperação e dependências da beta.26. Vincular a evidência da imagem, a matriz e o plano de
volta à beta.25. Aceite técnico quando a CI e a revisão de segurança estiverem atribuídas
à imagem final e o corte controlado estiver preparado. A divulgação requer regularização
pública. O piloto requer SMTP entregue, operação assistida e aceites de recuperação e Pix.

**Título do PR** — `fix(eixo): fechar a candidata 0.8.0-beta.26`

**Descrição do PR**

Corrige o estado das propostas após envio confirmado e protege a conciliação financeira de
repetições concorrentes. Aplica redação de credenciais Pix no Rails e no roteamento preparado
para o ingress. Distingue liveness de prontidão e corrige dependências de leitura de documentos.
Ajusta a confirmação do cadastro, a resolução de SMTP e a conferência pública da versão no ar.
Protege o cookie administrativo no Swarm, adiciona HSTS à borda do EIXO e disponibiliza
um backup completo verificável para instalações com storage local.

**Tipo** — Correção de defeitos e documentação operacional.

**Como reproduzir** — Em uma conta fictícia, envie e aceite proposta, liquide uma cobrança
de teste duas vezes e confira um lançamento. Restaure um anexo no laboratório, pare e recupere
Postgres e Redis e verifique login e processamento após a recuperação. Importar um PDF benigno
com texto. Conferir captura de confirmação e recuperação em relay local. No endereço
HTTPS do laboratório, abrir o Super Admin e verificar o cookie protegido. Comparar os
anexos e registros antes e depois da restauração em um destino descartável.

**Closes** — Preencher com a URL real da issue Linear e seu identificador no formato
`SIGLA-NÚMERO`, no workspace da equipe EIXO. Vincular este plano e o relatório de fechamento
nos dois lados. Abrir rascunho contra `main` quando houver ticket e autorização de envio.
Verificar a CI pelo SHA apresentado com `gh pr checks NUMERO --watch`. Confirmar backend,
frontend, imagem, migração e E2E e manter os artefatos por SHA. O conector Linear está disponível
para instalação, sem conexão nesta sessão. Referências fictícias não atendem o AGENTS.md.

## Regularizar a beta.25 publicada

A API, o SHA dentro dos contêineres Rails e Sidekiq, o registro de produção e a tag remota
confirmaram `0.8.0-beta.25` em `b0744f152f9f64fba565c04aed9ea53f6ad0f44c`. O índice público
é `sha256:13dabcac878db50169c65242ef54b1d36cf290adc6b0153ae33f432d76f844b1`.
O manifesto amd64 em uso é `sha256:b2afb3a50ed89e4da31df472aba8444ae9599e09b13337949bb9530c93325b9b`.

1. Em revisão separada de documentação, usar o registro datado de corte do PR #70, as
   [notas existentes](../release-notes/v0.8.0-beta.25.md) e a correção da política
   `ccf09f6960`. A política deve informar a etapa hospedada desligada e seu alcance.
   O guia de boas práticas já está no Git, mas retorna 404 no site publicado. A landing,
   os selos, README, novidades e versao.json são gerados pelo sincronizador.
2. Após autorização de manutenção pública, validar a tag remota e a seção datada da beta.25
   na main. Para o encerramento separado, execute a partir da main contendo as correções
   públicas. O comando cria a Release prévia se faltar, dispara a sincronização e publica
   o site. Para revisão prévia, o segundo comando é só leitura.

   ```bash
   ./deploy/encerrar-publicacao.sh
   node script/publico/conferir.mjs 0.8.0-beta.25
   ```
3. Conferir manualmente a política, termos, exclusão e boas práticas. O selo Latest permanece
   na versão estável. Publicar a candidata só depois de autorização, CI, imagem por digest,
   backup restaurável de banco e anexos, e pré-voo. Datar a entrada 0.8.0-beta.26 somente
   para o corte autorizado. Aguardar a API informar a versão em produção antes do anúncio.

As ações reprovadas são **Identificar beta no ar** e **Encontrar GitHub Release beta.25**.
A API informa beta.25, enquanto site e README mostram beta.21. A consulta oficial da Release
da beta.25 retornou 404. A regularização é editorial e operacional, com os insumos locais
prontos. [Roteiro de publicação](../PUBLICACAO.md).

## SMTP e cadastro

Em 28/12, `eixocrm.cv` usava DNS autoritativo de Hola.cv. Consultas públicas não retornaram
MX no domínio raiz ou em `app.eixocrm.cv`, nem SPF no TXT do domínio raiz. A consulta
`_dmarc.eixocrm.cv` resultou em NXDOMAIN. DKIM requer o seletor fornecido pelo relay, ainda
desconhecido. DNS de hospedagem ou ausência de MX não prova disponibilidade de relay de saída.
Rails e Sidekiq têm remetente e porta configurados e STARTTLS habilitado na VPS. Nenhum dos
serviços tem host SMTP configurado e a consulta de configuração do Super Admin não mostrou
endereço SMTP preenchido. A captura em laboratório continua sendo a evidência de entrega.

1. O proprietário indica uma caixa controlada e um relay existente que permita o remetente
   escolhido sem custo adicional. Fornece host, porta, modo TLS e remetente. Entrega a credencial
   diretamente por cofre ao operador. Se só houver um relay de outro domínio, usar o remetente
   autenticado desse domínio até validar a identidade de eixocrm.cv.
2. O operador verifica o certificado e a negociação TLS antes de autenticar, aplica os registros
   SPF/DKIM fornecidos pelo relay e publica DMARC conforme o domínio do remetente. Evitar
   múltiplos registros SPF. Validar alinhamento com o endereço From.
3. Configurar a mesma origem pública `https://app.eixocrm.cv` e a resolução SMTP em Rails e
   Sidekiq. Confirmar o efeito de qualquer configuração no Super Admin. Usar as variáveis
   e destinos de termos e política no [roteiro de SMTP](ACESSO_E_SMTP_BETA_26.md).
4. Na validação autorizada, executar convite, confirmação, recuperação, redefinição e alerta
   administrativo para a caixa controlada. Conferir worker, entrega, cabeçalhos de
   autenticação, host e validade dos links e recuperação efetiva. Registrar horário e resultado
   sem incluir URL com token. Cadastro público permanece fechado.

O cadastro público está fechado na VPS. A revisão final move para o Sidekiq a consulta de
usuário e as gravações que variam entre criação e recuperação no formulário público. O HTTP
valida os campos e enfileira uma operação comum, com conteúdo cifrado que expira em 30 minutos.
O worker respeita o fechamento do cadastro. Abertura futura requer relay validado, worker na
mesma revisão e com o mesmo `SECRET_KEY_BASE`, latência conferida sob carga e aceite operacional.

## Pix no ingress, logs e backups

Produção auditada em leitura. O serviço efetivo é Traefik 3.4.0, com arquivos distintos para
access e error logs, e sem a rota Pix dedicada da candidata aplicada. Rails e Sidekiq usam
`json-file`, 10 MB por arquivo e três arquivos. A configuração dos serviços não mostrou
ativação das integrações APM consultadas. Existe um Vector na stack Supabase. O encaminhamento
do EIXO por ele e cópias externas dos logs exigem inventário próprio.

A leitura integral dos dois arquivos correntes do Traefik examinou 660.645 linhas de acesso e
172.267 linhas de erro. A amostra de Rails e Sidekiq teve 1.000 linhas de cada. As três classes
de rota tiveram zero linhas com formato de token dentro do escopo verificado. Os arquivos do
Traefik não tinham cópias rotacionadas junto aos atuais nem montagem persistente para os logs.
Não foram identificadas regras do logrotate do host para eles ou entradas com nome de log no
diretório de backup conhecido. O histórico de tasks encerradas e cópias externas segue sem
comprovação. O Vector Supabase tem uma fonte Docker cujo filtro de exclusão não inclui o EIXO.
O encaminhamento efetivo e a retenção dos destinos precisam de aceite em staging.

Antes do piloto, verificar roteamento e retenções dos coletores por tráfego sintético em
staging. Inventariar destinos, cópias e acessos autorizados. Comparar em cada origem e guardar
somente janela, classe de rota e contagem. Validar que HTTP redireciona para HTTPS e que o
controle `/api` aparece nos logs, enquanto os marcadores fictícios Pix ficam ausentes dos
logs de erro, acesso, Rails e coletores. A regra dedicada preserva TLS, serviço e compressão.

Se qualquer cópia apontar exposição, restringir o acesso ao artefato e identificar no ambiente
os registros afetados, escopo e validade, sem exportar URLs. Para link público, reemitir a URL
por cobrança e revogar a anterior preservando valor, vencimento, estado e trilha da cobrança.
Para callback por cobrança, atualizar a automação coordenadamente e reconciliar eventos
pendentes. Para Bacen, alinhar por conta a troca com o PSP, incluir o mecanismo de assinatura
quando configurado e conferir a idempotência com evento sintético. Usar os identificadores
internos e as contagens como evidência. Rotação, limpeza de logs e alterações de coletores
requerem autorização própria.

## Corte, rollback e criptografia

- **Pré-voo para beta.26.** Verificar digests do candidato e da beta.25, código embalado,
  saúde do Rails, Redis, Postgres e Sidekiq, filas, espaço, flag de cadastro e IA pausada.
  Backup protegido de banco, anexos, configuração e storage efetivo com checksum.
  Restaurar fora da VPS de produção e conferir credenciais fictícias, login, exportação
  e leitura do anexo. Registrar o horário, o RPO e o RTO aceitos.
- **Corte autorizado.** Migrar primeiro na cópia. Confirme versão e migrações antes de
  trocar Rails e Sidekiq em produção. A etapa de cifra continua desligada. Se falhar a
  prontidão ou a fumaça, voltar ao digest da beta.25. A leitura do banco migrado com a
  beta.25 já passou em laboratório. Usar restauração somente quando a volta de imagem
  não recuperar a integridade, considerando escritas após o backup.
- **Ativação futura.** Após estabilizar a versão, validar `criptografar.sh --situacao`,
  confirmar e guardar as chaves fora da VPS, separadas do backup. Além do dump do script,
  guardar anexos. Ensaiar cifragem e leitura das credenciais fictícias, falha segura com
  chave errada e restore com o conjunto correto. Após a ativação autorizada, verificar com
  `EXIGIR=sim`, web e worker com a configuração efetiva e acesso legítimo ao cofre.
- **Rotação e volta após cifra.** Ensaiar `--trocar-chave` mantendo chaves antigas para
  leitura enquanto backups retidos precisarem delas. Usar a volta documentada que abre as
  credenciais antes de trocar para uma versão que não as suporte. Preservar o cofre.
  Atualizar a política só após conferência da ativação e do escopo, que exclui os tokens
  Pix e pessoais de busca. [Procedimento detalhado](../CRIPTOGRAFIA_CREDENCIAIS.md).

### Ordem operacional do corte autorizado

1. Confirmar CI e inspecionar os manifestos amd64 no GHCR. Registrar os digests da beta.25 e
   da beta.26, a versão via `/api` e `/app/.git_sha` em web e worker. Fixar a imagem por digest.
   Obter a janela, testar espaço, preparar drenagem, confirmar cadastro fechado, IA pausada e
   a etapa de cifra desativada. Guardar a especificação vigente dos dois serviços e os rótulos
   do Rails em armazenamento protegido.
2. Capturar `pg_dump -Fc`, configuração e cópia consistente dos anexos. Para storage local,
   fazer snapshot ou arquivo da montagem efetiva com escritas coordenadas. Para storage
   remoto, usar a recuperação consistente de objetos do provedor. Registrar checksums e
   validar o catálogo com `pg_restore --list`. Restaurar em banco novo e storage separado
   com `pg_restore --exit-on-error` e conferir login, conversa, anexo por checksum, financeiro,
   credenciais fictícias e filas. Anotar ponto de recuperação e duração.
3. Na cópia restaurada, executar o entrypoint Rails da imagem por digest com
   `bundle exec rails db:chatwoot_prepare` e conferir `bundle exec rails db:migrate:status`.
   Repetir o mesmo comando em contêiner avulso na rede interna na janela autorizada.
   Interromper o corte em qualquer erro. Não usar o atualizador genérico nesta janela
   controlada, pois ele reaplica a stack WhatsApp, expira backups e aciona a etapa pública.
4. No serviço Rails, aplicar os rótulos `eixo_pix` e HSTS de `deploy/app/eixo-app.yml`,
   inclusive o middleware HSTS nas duas rotas HTTPS, e definir `SECURE_COOKIES=true`.
   Trocar a imagem por digest nos serviços `eixoapp_eixo-rails` e `eixoapp_eixo-sidekiq`.
   Conferir as tasks e as sondas `/health` e `/api`, a revisão nos dois processos e o worker
   consumindo a fila esperada. Fazer fumaça da interface, login, anexo, financeiro, cadastro
   fechado e Pix com tráfego sintético autorizado no ambiente apropriado. Em HTTPS,
   verificar HSTS e o cookie do formulário do Super Admin com `Secure`, `HttpOnly` e
   `SameSite=Lax`. A sonda local `/health` continua HTTP.
5. Se falhar, reaplicar o digest da beta.25 nos dois serviços preservando os rótulos Pix.
   Se a beta.25 ainda registrar URLs no Rails, manter os caminhos Pix suspensos na borda
   do EIXO durante o rollback até haver redação equivalente. Combinar com o PSP a retenção
   de callbacks, orientar o atendimento e reconciliar pagamentos antes de reabrir.
   Conferir leitura sobre o banco migrado, prontidão, login e anexos. Se o banco ou storage
   perder integridade, interromper novas escritas, reconciliar os dados posteriores ao backup
   e restaurar o conjunto consistente. Se os dados já tiverem sido anunciados publicamente
   em beta.26, repetir o encerramento público depois de o `/api` confirmar o rollback.
6. Somente após a fumaça autorizada e a conferência da versão no ar, datar o changelog,
   registrar o corte e executar `./deploy/encerrar-publicacao.sh` conforme
   [PUBLICACAO.md](../PUBLICACAO.md). Verificar o pré-release, README, home, novidades,
   `versao.json`, guia, termos, privacidade e exclusão. O sincronizador usa a API de
   produção. Conferir manualmente que a política descreve a cifra e a retenção efetivas.

Durante a janela, acompanhar o baseline de latência e uso de disco, CPU e memória,
reinícios das tasks, `/health`, `/api` e tarefas em fila, retry e dead set. Registrar
horários e resultados agregados. Falha de prontidão persistente, divergência de
versão/SHA, perda de integridade, quebra de isolamento ou falha da fumaça financeira
acionam a pausa do corte e o passo de rollback. Definir com o operador o período de
observação e os limites de fila e recursos antes de liberar a janela.

## Janela separada para o Docker Desktop

Docker Desktop CLI 4.100.0, Engine 29.9.3. `docker-desktop` e `Ubuntu` rodam em WSL 2.
O disco de dados é `%LOCALAPPDATA%/Docker/wsl/disk/docker_data.vhdx` (77,59 GB).
O disco menor em `wsl/main/ext4.vhdx` é da distribuição. A montagem de dados
`/mnt/docker-desktop-disk` usou 55,55 GB e apresentou aproximadamente 970,56 GB disponíveis
no VHDX dinâmico. Essa capacidade virtual não equivale ao espaço físico liberável.
A diferença bruta entre comprimento e uso interno foi cerca de 22 GB antes da varredura,
sem promessa de recuperá-los integralmente. Medir outra vez no início da janela.

1. Autorizar uma janela de interrupção, inventariar serviços, volumes e políticas de reinício.
   Testar backup e guardar cópia íntegra do VHDX com o Docker Desktop completamente fechado.
2. Encerrar serviços ordenadamente. Parar o Docker Desktop e a distribuição
   `docker-desktop`. Se o arquivo continuar anexado, coordenar também o encerramento de WSL,
   pois `wsl --shutdown` afeta Ubuntu e outras aplicações.
3. Com o VHDX dinâmico desmontado, confirmar caminho e executar como administrador
   `Optimize-VHD -Path $arquivoConfirmado -Mode Full`. DiskPart com `select vdisk file=...`
   e `compact vdisk` é a alternativa suportada para disco dinâmico desmontado.
4. Medir VHDX e espaço no Windows, iniciar Docker, restaurar a operação dos serviços e
   conferir saúde, volumes, banco e filas. Guardar o backup até o aceite.

A compactação não foi executada. [Backup Docker Desktop](https://docs.docker.com/desktop/settings-and-maintenance/backup-and-restore/) · [Compactação Microsoft](https://learn.microsoft.com/windows-server/administration/windows-commands/compact-vdisk).
