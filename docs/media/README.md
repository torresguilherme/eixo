# Vídeo demonstrativo — Jornada comercial completa (EIXO)

**Arquivo:** [`eixo-demo-jornada-comercial.mp4`](./eixo-demo-jornada-comercial.mp4)

Demonstração real da proposta de valor do EIXO: **uma conversa se transforma em
oportunidade, em proposta, em cobrança Pix e, por fim, em receita registrada no
financeiro.** Tudo executado na aplicação em execução — não é mockup nem animação.

## Especificações técnicas

| Item | Valor |
|---|---|
| Resolução | 1920 × 1080 (16:9) |
| Captura | 2560 × 1440 (alto detalhe, para reenquadramento sem perda) |
| Quadros | 60 FPS |
| Codec | H.264 (High, level 4.2) |
| Container | MP4 (`+faststart`) |
| Duração | ~1 min 21 s (81 s) |
| Áudio | **Nenhum** (vídeo silencioso, sem faixa de áudio) |

## Fluxo mostrado (na ordem, na interface real)

1. **A conversa começa** — a cliente escreve pela canal de atendimento e o atendente
   responde, com as mensagens dos **dois lados** corretamente posicionadas.
2. **Do atendimento à oportunidade** — criação da negociação
   "Plano completo — Padaria Aurora" (R$ 2.480,00) vinculada à cliente no funil.
3. **Uma proposta profissional** — criação da proposta vinculada a contato e
   negociação, com o item e o total de R$ 2.480,00.
4. **A proposta chega à cliente** — o atendente **envia a proposta pela conversa**
   (recurso nativo: o link público é postado na conversa). A cliente abre a
   **página pública da proposta** e a **aprova** pelo botão *Aceitar proposta*.
5. **Da proposta aprovada à cobrança Pix** — com a proposta **Aceita**, o atendente
   usa **Gerar Pix desta proposta**; a cobrança nasce vinculada (valor, cliente e
   proposta) com **QR Code** e **código copia-e-cola** (BR Code EMV).
6. **O Pix chega à cliente** — o atendente **envia a cobrança Pix pela conversa**
   (recurso nativo). A cliente abre a **página pública do Pix** e responde na
   conversa: *"Pronto! Pagamento realizado."*
7. **Pagamento confirmado e financeiro atualizado** — a cobrança muda de
   **Pendente → Pago** e o lançamento de receita (**R$ 2.480,00**, situação *Pago*)
   aparece automaticamente no Financeiro, atualizando o saldo.

## Dados usados (fictícios e consistentes em todo o vídeo)

- **Cliente:** Ana Souza — `ana.souza@padariaaurora.example.com`
- **Empresa:** Padaria Aurora
- **Plano/valor:** Plano completo EIXO — **R$ 2.480,00**
- **Recebedor Pix:** EIXO TESTE / São Paulo — `financeiro@eixo.test`

## Notas de honestidade (o que o vídeo é e não é)

- Todas as telas foram executadas na **aplicação real**; os estados (proposta
  aceita, Pix pago, lançamento financeiro) resultam das ações mostradas, **não** de
  dados pré-fabricados.
- As mensagens da cliente chegam **ao vivo durante a gravação** pelo canal real de
  atendimento (widget), e a aprovação da proposta acontece na **página pública
  real** (`/p/:token`, botão *Aceitar proposta*) — não há botões ou fluxos fictícios.
- O compartilhamento da proposta e da cobrança Pix na conversa usa o **recurso
  nativo** do produto ("Mais ações → Enviar Proposta / Enviar Cobrança Pix").
- A **baixa financeira é automática**: ao confirmar o pagamento, o lançamento de
  receita é registrado sem passo manual extra.
- O Pix é um **BR Code EMV** gerado a partir da chave cadastrada (não depende de um
  PSP específico). O EIXO também aceita confirmação automática por webhook
  (`/webhooks/pix/:token`); o webhook **não aparece** no vídeo: no detalhe da
  cobrança, o bloco "Confirmação automática" (que exibe a URL) fica **coberto** por
  um painel na cor da interface, para não expor token ou URL sensível.
- A **tela de login não aparece** no vídeo (por conter credenciais de ambiente de
  demonstração); a gravação começa já autenticada, na jornada.
- O vídeo **não usa áudio, locução, música ou efeitos**. A câmera usa **reenquadres
  suaves** (ampliação de ~110% a ~132%) com entrada/saída em ~0,4–0,6 s e
  permanência de leitura; não há cortes de enquadramento nem saltos.

## Como foi produzido

- Captura com **Playwright** headless a 2560 × 1440; interfaces reais, sem
  sobreposições artificiais.
- Pós-produção em uma única recompressão: corte por ação (remoção de
  carregamentos, telas vazias e digitação repetitiva), cobertura do bloco de URL de
  webhook e câmera virtual contínua.
- **Sobre os 60 FPS:** a câmera virtual é recalculada **por quadro de saída a 60 FPS**
  (movimento de câmera genuinamente suave, sem duplicação de quadros de câmera). O
  conteúdo das telas é capturado a 25 FPS; como são interfaces praticamente estáticas
  (o que se move é a câmera e, pontualmente, um cursor), não há artefatos visíveis.
  A compensação de movimento por quadro (`minterpolate mci`) foi testada, mas é
  inviável nesta máquina (~90 min de render para ~80 s); a solução adotada entrega o
  mesmo resultado percebido em fração do tempo.

> Versão anterior preservada para comparação: `eixo-demo-jornada-comercial.v1.mp4`.
