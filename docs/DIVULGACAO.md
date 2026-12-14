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

> **Atualização (2026-12-14):** a pasta `enterprise/` **não é mais versionada**
> no repositório público (está no `.gitignore`). O que se distribui publicamente
> é **apenas o núcleo MIT**, ou seja, o **EIXO Community Edition**. Assim o
> repositório não carrega código sob a licença Enterprise da Chatwoot, o que
> elimina o risco de reivindicação. Detalhes em [`docs/LICENCA.md`](./LICENCA.md).

O registro técnico de que o código do EIXO (CRM, Pix, propostas, financeiro,
catálogo, agenda/consultas) foi escrito para o projeto e **não** deriva do
`enterprise/` do Chatwoot está em [`docs/LICENCA.md`](./LICENCA.md).

### O que isso significa na prática

- **Vender suporte, hospedagem ou implantação do EIXO:** permitido, sem
  obstáculo de licença — o que você entrega é código MIT. Você não está
  revendendo o `enterprise/` do Chatwoot.
- **O repositório público é Community Edition.** Quem clona recebe só o núcleo
  MIT. Se algum cliente precisar dos recursos Premium herdados (SAML, marca
  personalizada, auditoria, capacidade de agente, chamadas de voz), a pasta
  `enterprise/` teria de ser adicionada **por ele**, e aí o **cliente** precisa de
  uma assinatura válida do Chatwoot para usá-la em produção.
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

## Vender/distribuir com tranquilidade

A pasta `enterprise/` **já foi removida** do repositório público (ver topo deste
documento). O que se distribui é o **EIXO Community Edition**, sob MIT — sem
código sujeito à licença Enterprise da Chatwoot. Isso **elimina o principal risco
jurídico** da divulgação comercial.

Ainda assim, para faturar com segurança:

1. **Não reintroduza o `enterprise/` no repositório público.** Ele pode viver no
   seu ambiente local (já está no `.gitignore`), mas não deve voltar ao remoto.
2. **Deixe claro na proposta** que o que você entrega é o núcleo MIT e que
   recursos Premium herdados do Chatwoot exigiriam, do lado do cliente, uma
   assinatura própria com a Chatwoot.
3. **Mantenha o `LICENSE` e o `NOTICE`** intactos (a MIT exige o aviso de
   copyright do Chatwoot). O `NOTICE` reconhece a origem e a marca.
4. Se a operação crescer, uma **revisão jurídica leve** das suas condições de
   venda/suporte continua sendo boa prática — mas não é mais bloqueante para
   divulgar, porque o objeto da oferta é código MIT.
