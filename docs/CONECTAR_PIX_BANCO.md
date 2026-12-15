# Baixa automática do Pix pelo banco (padrão API Pix do Banco Central)

O EIXO gera a cobrança Pix (copia-e-cola e QR Code) sem precisar de banco
integrado. Para a cobrança virar **Paga** sozinha, e a receita entrar no
financeiro, o banco precisa avisar o EIXO quando o Pix cai.

Os bancos e provedores que oferecem a **API Pix** (Efí/Gerencianet, Inter,
Sicoob, Itaú, Banco do Brasil, Santander e outros) seguem o mesmo padrão do
Banco Central: você cadastra **um endereço de webhook na sua chave Pix** e o
banco manda para ele cada Pix recebido.

> **Situação:** o recebimento segue o padrão oficial e tem testes automáticos,
> mas **ainda não foi validado com um banco real**. Faça o primeiro teste com
> uma cobrança de valor baixo.

## Como o EIXO reconhece o pagamento

Cada cobrança do EIXO pode ter um **txid** (identificador da transação, até 25
letras e números). Ele vai dentro do QR Code. Quando o banco avisa um Pix com
esse txid e valor igual ou maior que o da cobrança, o EIXO marca a cobrança
como paga. Pix sem txid conhecido, ou com valor menor, é ignorado e a cobrança
fica pendente para alguém conferir.

**Por isso, preencha o txid nas cobranças** que devem ter baixa automática.

## 1. Copiar o endereço no EIXO

**Pix › Configurações** (administrador). No quadro do webhook aparece o
**Endereço para o seu banco (padrão API Pix do Banco Central)**, no formato:

```
https://app.eixocrm.cv/webhooks/pix/bacen/<id da conta>/<token>
```

O token é derivado do segredo de webhook da conta. **Girar o segredo troca o
endereço**: depois de girar, cadastre o novo no banco.

## 2. Cadastrar no banco

No painel ou na API do seu banco, configure o webhook da **chave Pix** que
aparece nas cobranças do EIXO com esse endereço. O padrão do Banco Central
acrescenta `/pix` no fim do endereço ao enviar; o EIXO aceita com e sem.

O padrão pede **mTLS** (certificado do banco na conexão). Em servidor comum,
atrás de proxy, isso não é possível; os provedores oferecem a opção de
**dispensar o mTLS** quando o endereço já leva um segredo, que é o caso do
EIXO. Exemplos:

- **Efí:** ao cadastrar o webhook, envie o cabeçalho
  `x-skip-mtls-checking: true`.
- **Inter, Sicoob e outros:** procure no painel a opção de webhook sem mTLS ou
  com autenticação por URL. Se o banco só aceitar mTLS, a confirmação continua
  podendo ser marcada à mão.

Ao cadastrar, alguns bancos mandam uma notificação de teste; o EIXO responde
`200` e não altera nada.

## 3. Testar

1. Crie uma cobrança de R$ 1,00 com txid `TESTE1`.
2. Pague pelo app do banco usando o QR Code do EIXO.
3. Em alguns segundos a cobrança fica **Paga** e o lançamento aparece no
   **Financeiro**.

Se não mudar, veja no painel do banco se o webhook foi entregue e com qual
resposta: `401` é endereço com token errado (cadastre o atual); `200` sem
baixa é txid diferente ou valor menor que o da cobrança.

## Outra forma: automação própria

O endereço antigo, uma URL por cobrança (`/webhooks/pix/<token da cobrança>`)
com assinatura HMAC (`X-Pix-Timestamp` e `X-Pix-Signature`), continua valendo
para quem integra por uma automação própria (n8n, Make etc.).
