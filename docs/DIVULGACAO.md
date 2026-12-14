# Divulgar e vender o EIXO

O que fazer antes de divulgar o repositório e, principalmente, antes de oferecer o
EIXO comercialmente (suporte, hospedagem, consultoria). Este documento descreve
o caminho seguro; **não é parecer jurídico**.

## O que o EIXO é

O EIXO é um fork do [Chatwoot](https://github.com/chatwoot/chatwoot), mantido por
**Guilherme Torres**. É um projeto independente: **não é afiliado, patrocinado
nem endossado pela Chatwoot Inc.** Atribuição e licenças estão em [`NOTICE`](../NOTICE)
e [`LICENSE`](../LICENSE).

## A divisão de licenças (o ponto que importa para vender)

| Parte | Licença | O que você pode fazer |
| --- | --- | --- |
| Tudo **fora** de `enterprise/` | **MIT (Expat)** | Usar, modificar, distribuir e **vender** livremente, mantendo o aviso de copyright. |
| A pasta **`enterprise/`** | **Chatwoot Enterprise License** | Copiar/modificar para **desenvolvimento e teste**. **Uso em produção exige assinatura válida do Chatwoot**; o código não pode ser movido para fora da pasta. |

O registro técnico de que o código do EIXO (CRM, Pix, propostas, financeiro,
catálogo, agenda/consultas) foi escrito para o projeto e **não** deriva do
`enterprise/` do Chatwoot está em [`docs/LICENCA.md`](./LICENCA.md).

### O que isso significa na prática

- **Vender suporte, hospedagem ou implantação do EIXO:** permitido, sem
  obstáculo de licença — o que você entrega é código MIT (próprio ou herdado do
  núcleo do Chatwoot). Você não está revendendo o `enterprise/` do Chatwoot.
- **Se a instalação do cliente incluir a pasta `enterprise/`** (recursos Premium
  herdados: SAML, marca personalizada, auditoria, capacidade de agente, chamadas
  de voz), o **cliente** precisa de uma assinatura válida do Chatwoot para usar
  esses recursos em produção. Deixe isso explícito na proposta.
- **Não copie arquivos de `enterprise/` para fora da pasta** para "esconder" a
  dependência. O código do EIXO fica no núcleo (`app/`, `lib/`, `spec/`).

## Antes de divulgar: checklist

### Repositório

- [x] Repositório **público** em *Settings → General → Danger Zone*. *(feito)*
- [x] **Code security** ativo em *Settings → Code security*: *Dependabot alerts*,
      *Secret scanning* e *Push protection*. *(Dependabot security updates,
      secret scanning e push protection ativos desde 2026-12-14.)*
- [x] Histórico enxuto (sem vídeos/capturas pesados — ver `docs/OPENSOURCE.md`).
      *(feito: ~675 MB → 284 MB.)*
- [x] `NOTICE`, `LICENSE`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, `CONTRIBUTING.md`
      presentes e com a marca EIXO.

### Produto

- [ ] Promessas alinhadas com o que o EIXO faz hoje (ver os **Limites conhecidos**
      no topo do [`README`](../README.md) e [`docs/PRODUTO.md`](./PRODUTO.md)):
      WhatsApp via Evolution API (Baileys, não oficial) com QR Code — **sem** API
      oficial da Meta, templates HSM ou voz; Pix com cobrança e webhook, mas
      baixa automática depende de **PSP**; Instagram depende de app Meta e HTTPS
      público.
- [ ] Uma instância de demonstração ao vivo (opcional, mas ajuda muito na
      divulgação). Se criar, use dados fictícios e deixe o cadastro público
      desligado (`ENABLE_ACCOUNT_SIGNUP=false`).

### Divulgação técnica

- [ ] Post com o que o projeto **faz**, **como instalar** (link para
      `docs/DEPLOY_VPS.md`) e **o que ainda não faz**.
- [ ] Deixe claro que é um fork do Chatwoot e agradeça ao projeto original.
- [ ] Leve o repositório, não um "produto fechado": a transparência é o ativo.

## Modelo de posicionamento comercial

- **Público:** pequenas empresas que vendem e atendem pelo WhatsApp.
- **Diferenciais próprios do EIXO** (o Chatwoot não traz pronto): Pix com baixa
  automática, financeiro, propostas com aceite, agenda de consultas e **dados no
  servidor do próprio cliente**.
- **Argumento de custo:** auto-hospedado, **sem cobrança por usuário** — ao
  contrário de soluções SaaS por assento.
- **Cuidado:** não prometa o que ainda está no roadmap (ver
  [`docs/PRODUTO.md`](./PRODUTO.md) e o
  [roadmap do Super Admin](./super-admin-roadmap.md)).

## Segredos e privacidade

- Nunca publique o `.env` real (já está no `.gitignore`). Detalhes e a
  verificação feita estão em [`docs/OPENSOURCE.md`](./OPENSOURCE.md).
- Dados de clientes ficam no servidor de quem instala — use isso como argumento
  de privacidade (LGPD), mas **não** prometa conformidade automática.

## Se você pretende vender/distribuir com `enterprise/`

Providencie uma **revisão jurídica** da sua situação antes de faturar. Este
documento e o [`NOTICE`](../NOTICE) registram a origem e a divisão de licenças,
mas a decisão legal é do mantenedor. Um caminho mais simples, se a intenção
comercial for forte, é **remover a pasta `enterprise/`** do repositório público
e oferecer só o núcleo MIT — o que elimina o risco, ao custo dos recursos Premium
herdados.
