# Identidade transacional da beta.27

A branch `feat/identidade-transacional-beta27` parte de `b7be246ed6`.
A candidata beta.26 e as evidências de operação ficam nas worktrees originais.
A beta.25 continua em produção e o cadastro público permanece fechado.

## Autenticação

O layout compartilhado usa o logotipo da instalação, os tokens do projeto
e a jornada de atendimento, negociação, proposta, pagamento e financeiro.
A entrada do formulário e a animação do eixo obedecem a
`prefers-reduced-motion`. Login, SSO, recuperação, redefinição, confirmação,
verificação de e-mail e cadastro usam o mesmo layout. O convite continua
abrindo a redefinição existente, com a validação de token no backend.

O Playwright comparou 12 capturas do login anterior com a nova versão em
320, 390, 768, 1024, 1440 e 1920 px, nos dois temas. A validação inteira
registrou 36 combinações de tela e viewport e exercitou foco, teclado,
carregamento, erro de credencial, retorno da recuperação, confirmação
inválida e bloqueio de cadastro. Os testes de erro de credencial e resposta
de recuperação controlaram as respostas HTTP. Não houve overflow, erro
JavaScript ou violação nas regras axe WCAG 2 A/AA e 2.1 AA avaliadas.
O teste separado confirmou animação no modo normal e ausência no modo reduzido.

## E-mails

O layout HTML usa tabela de apresentação, estilos inline, largura máxima de
560 px e logotipo oficial em PNG. Os textos e links permanecem legíveis com
imagens desativadas. O layout de texto é explícito. Convite, confirmação,
recuperação e avisos de segurança têm conteúdo próprio em texto simples.
Avisos operacionais em Liquid preservam os links HTTP, HTTPS e mailto no texto.
Os seis avisos da demonstração usam o novo layout e o link de portabilidade.

O parent mailer do Devise monta a URL antes de renderizar as duas alternativas
MIME. O convite gera um único token e o teste verifica o digest persistido.
Os jobs continuam usando `Devise::Mailer`. O resolver de templates no banco
usa o escopo de cada busca, preserva a precedência de instalação, conta e
caixa e deixa a seleção de texto simples para os arquivos de texto.

O Rails gerou 18 pares de prévia em HTML e texto com dados fictícios. O
Chromium verificou 54 renderizações em 320, 390 e 800 px. A galeria local
`eixo-e2e-evidence/identidade-beta27/index.html` reúne os comparativos,
as prévias e os relatórios. Os tokens das prévias são marcadores inertes.
A renderização nativa em Gmail, Outlook e Apple Mail permanece pendente.

Em 28/12, o relay Brevo aceitou seis prévias direcionadas à caixa autorizada,
identificadas por `identity-<fluxo>-20261228T195703Z@eixocrm.cv`. A lista inclui
convite, confirmação, recuperação, segurança, atendimento e fim da demonstração.
O ensaio usou a identidade visual renderizada, logo inline e links inertes.
A aceitação pelo SMTP não comprova recebimento. A homologação continua
dependente do Gmail e dos eventos transacionais do Brevo, que não estavam
acessíveis no ambiente de execução.

Os links de autenticação saem do Rails diretamente para o host da aplicação.
A documentação pública do Brevo descreve rastreamento e anonimização. A
verificação da reescrita exige comparar o destino original com o recebido,
sem guardar o token. A configuração do Brevo ficou como estava.
[Relatórios transacionais do Brevo](https://help.brevo.com/hc/en-us/articles/208858829-Review-your-transactional-email-reports).

## Regressões verificadas

- Vitest executou 37 exemplos de autenticação e rotas.
- RSpec executou 61 exemplos com sucesso na imagem local de teste. O conjunto
  incluiu Devise, mailers, templates no banco, isolamento de contas, demonstração
  de dez dias, exportação CSV/XLSX/PDF, expiração, aviso e eliminação do blob.
  Uma primeira execução com montagem do checkout no Windows falhou no
  PDF. O reteste com os arquivos copiados para a imagem passou.
- Uma bateria adicional executou 128 exemplos sem falhas, incluindo
  WebSockets, notificações e anexos, exportações, financeiro, base de
  conhecimento, diagnóstico de IA, restauração de portabilidade e filtro Pix.
- Um ensaio HTTP com oito sessões simultâneas e duas contas independentes
  usou 10 mil contatos e 2 mil conversas fictícias. As 320 respostas
  corresponderam ao esperado, com 128 leituras autorizadas, 128 recusas de
  acesso à conta alheia e 64 registros fora do escopo. A medição local ficou
  em p50 de 111 ms e p95 de 195 ms. O ensaio de carga cobriu contatos e
  conversas. As demais superfícies foram verificadas na bateria de testes.

O aceite de entrega externa, a auditoria de carga representativa entre contas
e os gates operacionais continuam na matriz de prontidão comercial.
