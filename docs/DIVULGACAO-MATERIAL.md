# Material de divulgação do EIXO

Textos prontos para copiar e colar. Ajuste o tom conforme o canal.

Link principal: **https://github.com/torresguilherme/eixo**
Site: **https://eixocrm.cv/**

---

## Estado atual

Tudo abaixo **já foi feito** no repositório:

- ✅ Repositório **público**, com descrição, tópicos e homepage (`https://eixocrm.cv/`).
- ✅ **Community Edition (MIT)**: a árvore atual da `main` e a imagem `0.7.3`
  excluem `enterprise/`. A regularização dos artefatos históricos está no checklist.
- ✅ **Discussions**, **Issues** e **Secret scanning + Push protection** ativados.
- ✅ CI executado no modo Community.
- ✅ **0 vulnerabilidades conhecidas nas dependências npm de produção** na revisão
  da `0.7.3` (`pnpm audit --prod`).
- ✅ **Releases publicadas** até a **v0.7.3** (a página de Releases bate com o README).
- ✅ Material de post pronto (LinkedIn, X, grupos, Reddit) e FAQ deste documento.

## Antes de publicar os textos

- [ ] Confirmar a retirada do código Enterprise das referências e imagens públicas
      históricas. Veja o [checklist técnico](./DIVULGACAO.md#antes-de-divulgar-checklist).
- [ ] Validar a instalação e a restauração de um backup da versão que será divulgada.

- [ ] **Social preview do repositório** (a imagem que aparece quando o link é
      compartilhado no LinkedIn/WhatsApp). Não há endpoint de API; faça em
      *Settings → General → Social preview* e suba
      `.github/screenshots/header.png` (1200×630 é o ideal).
- [ ] **Conferir o CI** do commit atual na aba *Actions* (deve estar verde antes
      de postar).
- [ ] **Adaptar/escolher o texto** abaixo conforme o canal e postar.

---

## LinkedIn (post principal)

> **Estou colocando no ar o EIXO — CRM, atendimento e automação com IA em um só
> lugar, de código aberto e em português.**
>
> Todo mundo que atende pelo WhatsApp conhece a dor: uma conversa no WhatsApp,
> um pedido por e-mail, um cliente que veio do Instagram, uma planilha de
> negociações — cada coisa num canto diferente. O EIXO nasceu da vontade de
> juntar tudo isso numa caixa de entrada só.
>
> O que ele faz hoje:
> 🗂️ Caixa de entrada omnichannel (WhatsApp, e-mail, Instagram, site, Telegram…)
> 📈 CRM com funil de vendas, contatos e empresas
> 🤖 Agente de IA para responder no WhatsApp com os dados da sua empresa
> 💸 Financeiro, propostas com aceite, Pix (cobrança e confirmação) e agenda
> 🚀 Automações, relatórios e central de ajuda
>
> É **código aberto (MIT)** e feito para rodar no servidor de quem usa: os dados
> ficam com você, e não há cobrança por usuário.
>
> Está em desenvolvimento ativo — o roadmap e os limites conhecidos (ex.: o
> WhatsApp usa Evolution API, sem API oficial da Meta) estão no repositório, com
> honestidade.
>
> Repositório: https://github.com/torresguilherme/eixo
> Site: https://eixocrm.cv/
>
> Comentários, ideias e pull requests são muito bem-vindos. 🚀
>
> #OpenSource #CRM #Atendimento #WhatsApp #IA #DesenvolvimentoWeb #SaaS

---

## LinkedIn (versão curta — para quem prefere post direto)

> Publiquei o **EIXO**, um projeto de código aberto (MIT) que reúne **CRM,
> atendimento omnichannel e IA** para equipes que vendem e atendem pelo WhatsApp.
>
> Roda no seu servidor, em português, sem cobrança por usuário. Ainda em
> evolução — o roadmap e os limites estão todos documentados no repositório.
>
> https://github.com/torresguilherme/eixo
>
> #OpenSource #CRM #WhatsApp #IA

---

## X / Twitter (thread de 3 posts)

**1/3**
> Coloquei no ar o EIXO: CRM + atendimento omnichannel + IA, de código aberto e
> em português. Uma caixa de entrada para WhatsApp, e-mail, Instagram, site e
> mais. MIT, self-hosted, sem cobrança por usuário.
> https://github.com/torresguilherme/eixo 🧵

**2/3**
> O que já dá pra usar: funil de vendas, contatos e empresas, agente de IA no
> WhatsApp, financeiro, propostas com aceite, Pix, agenda, automações e
> relatórios.
> Tudo no seu servidor — os dados ficam com você.

**3/3**
> Está em desenvolvimento ativo e documentado com honestidade (inclusive nos
> limites: WhatsApp via Evolution API, sem API oficial da Meta).
> Feedback e PR são bem-vindos!
> https://github.com/torresguilherme/eixo

---

## Grupos de WhatsApp / Telegram (mensagem curta)

> Pessoal, queria compartilhar um projeto que venho desenvolvendo: o **EIXO**,
> uma plataforma de **atendimento + CRM + IA** de código aberto (MIT), em
> português.
>
> A ideia é simples: juntar WhatsApp, e-mail, Instagram, site e outros canais
> numa caixa de entrada só, com funil de vendas e agente de IA. Roda no seu
> próprio servidor, sem cobrança por usuário.
>
> Repositório: https://github.com/torresguilherme/eixo
>
> Quem quiser testar, me chama — feedback ajuda demais! 🙏

---

## Reddit (r/brdev, r/opensource, r/selfhosted) — em inglês para subs gringos

> **EIXO — an open-source CRM + omnichannel support + AI platform (MIT)**
>
> I've been building EIXO, an open-source alternative that brings CRM, a unified
> inbox (WhatsApp, email, Instagram, website, Telegram…) and an AI agent into one
> place. It's self-hosted, MIT-licensed, and localized in Brazilian Portuguese.
>
> It's built on top of Chatwoot (thanks to the Chatwoot team), with own modules
> for sales pipeline, proposals, Pix payments, finance, calendar and campaigns.
>
> Note: the public repo is the Community Edition — it does **not** ship the
> Chatwoot `enterprise/` directory, which has its own restrictive license. What's
> here is MIT.
>
> Repo: https://github.com/torresguilherme/eixo
>
> Feedback is very welcome. Happy to answer questions about the architecture or
> the WhatsApp (Evolution API) integration.

---

## FAQ — respostas prontas (para os comentários)

**"Dá para instalar fácil?"**
> Sim, tem um guia de deploy para VPS a partir de 2 GB (x86 ou ARM) em
> `docs/DEPLOY_VPS.md`, e imagens prontas no GHCR. Se quiser, eu te ajudo passo a
> passo.

**"É grátis?"**
> O código é MIT — você pode usar, modificar e até vender. Self-hosted, sem
> cobrança por usuário.

**"Funciona com a API oficial do WhatsApp da Meta?"**
> Hoje usa a Evolution API (motor Baileys, não oficial) com conexão por QR Code.
> A API oficial da Meta ainda não está suportada — está no roadmap.

**"É o Chatwoot?"**
> O EIXO nasceu de um fork do Chatwoot e é um projeto independente (não
> afiliado). Obrigado à equipe do Chatwoot pela base — a atribuição está no
> `NOTICE`.

**"Posso usar comercialmente na minha empresa?"**
> Pode. O que está publicado é o EIXO Community Edition, sob MIT.

**"Por que a pasta enterprise/ não está no repositório?"**
> Por licença: esse código da Chatwoot tem uma licença própria que não permite
> distribuir sem assinatura. O EIXO público distribui só o núcleo MIT. Para os
> recursos premium herdados, a pasta precisaria ser adicionada por quem for usar,
> com assinatura válida da Chatwoot.

---

## Ordem sugerida de publicação

1. **Primeiro**, garanta o **CI verde** e abra o repositório no navegador para
   ver o link bonito (capa, descrição, tópicos).
2. Publique no **LinkedIn** (post principal) — é o canal com mais alcance para o
   seu público.
3. Compartilhe nos **grupos** de WhatsApp/Telegram que você participa.
4. Poste no **X** e no **Reddit**.
5. Reserve 1–2 horas no dia para **responder comentários** — é o que multiplica o
   alcance e passa credibilidade.
