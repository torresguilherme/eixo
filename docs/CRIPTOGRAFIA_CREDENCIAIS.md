# Criptografia das credenciais

O EIXO oferece cifragem opcional para os campos de credenciais listados abaixo. A gravação cifrada fica
**desligada até a ativação**. O registro do deploy da beta.25 indica que essa etapa está desativada na
instância hospedada. Até o backfill, backups podem conter credenciais em texto.

## Campos abrangidos após a ativação

| Onde | Credencial |
|---|---|
| WhatsApp (oficial, 360dialog, QR Code) | Token, chave da API, segredo do webhook e PIN dentro de `provider_config` |
| Twilio | Token da conta e segredo da chave da API |
| SMS, e-mail | Token do provedor, senha de IMAP e SMTP, tokens do Google e da Microsoft |
| Instagram, Facebook, Telegram, Line, TikTok | Tokens de acesso |
| API e chat do site | Chave de verificação de identidade (HMAC) |
| Integrações e webhooks | Token de acesso, chaves dentro de `settings`, segredo de assinatura |
| Configurações da instalação | Valores cujo nome indica segredo, no banco e no Redis |
| Google Agenda, Shopify, robôs | Tokens e segredos |

As demais chaves de `provider_config` continuam legíveis, porque o sistema pesquisa por elas.

## Como funciona

- A cifra é a do próprio Rails, **Active Record Encryption** (AES-256-GCM). O EIXO só escolhe quais
  campos dentro de um JSON passam por ela (`lib/credential_vault.rb`).
- As chaves ficam no `.env` do servidor, nunca no banco.
- A leitura aceita valor cifrado e valor antigo em texto. A gravação cifra quando
  `ENCRYPT_CHANNEL_CREDENTIALS=true` e as três chaves existem.
- Um valor que não abre com as chaves atuais gera erro. Ele nunca segue para o provedor como texto.
- O navegador recebe as credenciais mascaradas (`••••••••` e os quatro últimos caracteres). Salvar a tela
  sem trocar a máscara mantém o valor guardado. Mudar o servidor de e-mail exige digitar a senha de novo.

## Chaves

| Variável | Pode ser trocada? |
|---|---|
| `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY` | Sim, com `--trocar-chave` |
| `ACTIVE_RECORD_ENCRYPTION_PREVIOUS_PRIMARY_KEYS` | Chaves antigas, só para leitura |
| `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY` | Não |
| `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` | Não |

**Sem as chaves, as credenciais cifradas não podem ser recuperadas.** Guarde uma cópia num cofre de
senhas, separada dos backups do banco. As mesmas chaves habilitam a verificação em duas etapas.

## Ativar

Só depois que a versão nova estiver no ar e estável.

```bash
./deploy/app/criptografar.sh --situacao                       # só conta, não muda nada
./deploy/app/criptografar.sh                                  # faz backup, cria as chaves e cifra
./deploy/app/criptografar.sh --copiar-chaves chaves-eixo.txt  # leve para um cofre de senhas
```

O script pode ser repetido: ele continua de onde parou e nunca gera chaves novas por cima das atuais.
Nenhuma etapa mostra credenciais.

Fora da VPS, os comandos equivalentes são `rails credentials:status`, `credentials:encrypt`,
`credentials:decrypt` e `credentials:rotate`. Com `EXIGIR=sim`, `credentials:status` falha se restar
alguma credencial em texto.

## Trocar a chave

`./deploy/app/criptografar.sh --trocar-chave` gera uma chave nova, mantém a antiga para leitura e cifra
tudo de novo. Só retire a chave antiga do `.env` quando nenhum backup que você queira restaurar depender dela.

## Voltar a uma versão anterior

| Situação | O que fazer |
|---|---|
| Criptografia ainda desligada | Trocar a imagem. Não há nada a desfazer |
| Criptografia ligada | `./deploy/app/atualizar.sh --voltar`: desliga a opção, abre as credenciais e troca a imagem |

Versões até a beta.21 não leem os valores cifrados dentro dos JSON. Trocar a imagem à mão, sem o script, deixa
esses canais sem enviar até rodar `credentials:decrypt`. As chaves devem continuar no `.env`.

## Backups

- Um backup feito antes da ativação tem credenciais em texto. Depois de ativar, apague os antigos quando
  não precisar mais deles e trate os que ficarem como segredo.
- Para restaurar um backup cifrado, use as chaves da época em que ele foi feito.

## Limites

- Quem controla o servidor tem o banco e as chaves. A criptografia não protege desse caso.
- `access_tokens.token` (tokens da API de cada pessoa) e `pix_charges.webhook_token` continuam em texto,
  porque o sistema procura o registro pelo próprio valor. Eles exigem outra solução, com resumo (hash).
- A chave é uma só para a instalação. O isolamento entre empresas continua nas permissões e consultas.
- Segredos que a pessoa precisa copiar para outro sistema continuam visíveis para administradores.
