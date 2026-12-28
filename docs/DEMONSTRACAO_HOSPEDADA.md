# Demonstração hospedada

A Community Edition do EIXO CRM é gratuita e pode ser instalada em infraestrutura própria.
Hospedagem, manutenção, backups e suporte gerenciados fazem parte de uma oferta separada.
[Licenciamento](LICENCA.md) · [Instalação](DEPLOY_VPS.md)

## Ciclo da conta

- A demonstração depende de instância dedicada, hCaptcha, limite de cadastros por IP,
  capacidade reservada, política versionada e SMTP. O cadastro vem desabilitado.
- O e-mail precisa ser confirmado nos três dias seguintes ao cadastro. A confirmação
  inicia dez dias de uso. Aos dez dias, a conta entra no modo de exportação.
- O prazo de exportação padrão é de sete dias. A interface mostra os prazos e avisos.
  Contatos podem ser exportados em CSV, Excel ou PDF. Para mais de mil contatos, use CSV.
  A exportação de conversas inclui CSV e histórico em um pacote ZIP.
- Ao fim da retenção, a aplicação bloqueia o acesso ao conteúdo. O job de encerramento
  roda a cada 30 minutos, remove o workspace e aciona as exclusões dependentes pela fila.
  A exclusão do usuário depende da ausência de vínculos com outras contas. A validação
  operacional deve conferir o término das filas, a ausência de registros e artefatos
  ativos e a expiração dos backups pelo ciclo documentado da hospedagem.

## Transferência para instalação própria

O operador usa `bin/tenant-portability export` com o identificador da conta, o usuário
administrador e a impressão digital verificada da chave GnuPG do destinatário. A
exportação cria um arquivo cifrado que pode ser transportado ao servidor de destino.
Em uma instalação de destino compatível, `bin/tenant-portability restore` verifica
o pacote em dry-run por padrão. Use `--apply --user ID` com a senha local do proprietário
para efetivar a importação. Confirme as contagens, vínculos e documentos e reconfigure
as integrações. Credenciais de conectores, sessões e configurações do serviço hospedado
ficam fora do pacote.

## Homologação

A beta.27 é experimental. O laboratório exercitou criação, confirmação, uso permitido,
expiração, reserva vencida, exportação, exclusão com preservação de outra conta,
retentativa após recusa SMTP simulada e transferência de pacote fictício com GnuPG.
O cenário de aceite em ambiente dedicado ainda exige relay e caixa reais, prova de
expiração dos backups e verificação das exclusões assíncronas e dos objetos de storage
em massa representativa. Mantenha o cadastro público fechado até esse aceite.
