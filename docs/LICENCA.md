# Licença: o que pode sair de `enterprise/`

O EIXO é um fork do Chatwoot. O arquivo `LICENSE` divide o código em duas partes:

- **`enterprise/`**: licença comercial do Chatwoot (`enterprise/LICENSE`). Esse
  código só pode ser usado nos termos dela; não pode ser copiado para fora da
  pasta para escapar dessa licença.
- **Todo o resto**: licença MIT, que permite usar, modificar e redistribuir,
  mantendo o aviso de copyright.

## Remoção do `enterprise/` da distribuição pública (2026-12-14)

Desde a `v0.7.3`, o checkout da versão Community Edition exclui a pasta
`enterprise/`. O `.gitignore` também mantém a pasta fora de novos commits, e o
`.dockerignore` a exclui das imagens construídas localmente. A licença
`enterprise/LICENSE` proíbe explicitamente *"copiar,
mesclar, publicar, distribuir, sublicenciar e/ou vender"* o Software Enterprise
sem uma assinatura válida da Chatwoot — mantê-la num repositório público é
justamente o cenário que essa cláusula veda. A ausência da pasta na versão
atual não comprova a limpeza do histórico, das referências de PR e dos
artefatos publicados anteriormente. Confira essas cópias no
[checklist de divulgação](./DIVULGACAO.md#antes-de-divulgar-checklist).

O que isso significa na prática:

- **O produto continua 100% funcional.** O código do núcleo não referencia
  `Enterprise::` diretamente (0 ocorrências); a integração é feita pela flag
  `ChatwootApp.enterprise?`, que só é verdadeira quando a pasta existe
  (`lib/chatwoot_app.rb`). Sem a pasta, o EIXO roda como **Community Edition**,
  sob MIT.
- **Perde-se as features premium** que viviam em `enterprise/` (Captain,
  relatórios avançados, papéis customizados, chamadas, etc.) para quem clona o
  repositório público. Elas não fazem parte da oferta open-source.
- **Localmente**, a pasta pode continuar no seu disco (não versionada) para
  desenvolvimento. Uma cópia de segurança foi feita antes da remoção.
- **O que é original do EIXO permanece no núcleo.** A auditoria de 10/12/2026
  (abaixo) confirma que nenhum dos 329 arquivos movidos de `enterprise/` para o
  núcleo deriva do código enterprise do Chatwoot — são módulos escritos para o
  EIXO (CRM/funil, Pix, propostas, financeiro, catálogo, agenda, campanhas) e
  já estão sob MIT.

## Como foi verificado (10/12/2026)

O histórico do EIXO começa num commit único (`d3db1ee38`, "initial EIXO v0.1.0
release"), então a comparação foi feita contra o próprio Chatwoot
(`chatwoot/chatwoot`, branch `develop`, commit `adec817fef`):

1. **Mesmo caminho.** Nenhum dos 339 arquivos existe com o mesmo caminho no
   Chatwoot.
2. **Mesmo conteúdo.** Nenhum dos 339 tem conteúdo idêntico (mesmo hash) a
   qualquer arquivo do Chatwoot. Os 697 arquivos de `enterprise/` que são
   idênticos aos do Chatwoot continuam em `enterprise/`.
3. **Conteúdo parecido.** Cada arquivo movido foi comparado linha a linha com
   os 633 arquivos `.rb`, `.vue` e `.js` de `enterprise/` do Chatwoot. Os maiores
   índices de coincidência vêm de linhas padrão do Rails e do próprio
   Chatwoot, não de código copiado:
   - políticas de permissão (`*_policy.rb`, até 80%): só as linhas
     `@account_user.administrator?` / `@account_user.agent?`, o jeito padrão de
     checar papel no Chatwoot (`ApplicationPolicy` é MIT);
   - controllers (até 24%): `def index`, `def create`, `private`,
     `def permitted_params`;
   - views `.jbuilder` (50%): arquivos de 2 linhas que só chamam o partial.
4. **Nomes de arquivo.** Os 7 nomes que também existem em `enterprise/` do
   Chatwoot são genéricos (`index.json.jbuilder`, `accounts_controller.rb`,
   `documents_controller.rb`, `summary_service.rb`…) e o conteúdo é diferente.

Os módulos movidos (CRM/funil de vendas, Pix, propostas, financeiro, catálogo,
agenda/consultas, rastreamento de campanhas) não existem no Chatwoot: foram
escritos para o EIXO e só estavam em `enterprise/` por organização.

## Conclusão

Nada do que saiu de `enterprise/` deriva do código enterprise do Chatwoot. O
código pode ficar no núcleo, sob a licença MIT.

## Regras para daqui em diante

- **Código novo do EIXO vai no núcleo** (`app/`, `lib/`, `spec/`), nunca em
  `enterprise/`.
- **Não copie nem adapte arquivos de `enterprise/`** para fora da pasta. Se uma
  funcionalidade do EIXO precisar de algo que só existe lá, escreva do zero ou
  mantenha a dependência dentro de `enterprise/`.
- **Mantenha o `LICENSE` e o aviso de copyright do Chatwoot.** A licença MIT
  exige isso.
- **Ao sincronizar com o Chatwoot** (`docs/upstream-sync.md`), arquivos novos em
  `enterprise/` continuam sob a licença comercial.
- **Para refazer a verificação:** `git remote add upstream
  https://github.com/chatwoot/chatwoot.git`, `git fetch upstream develop` e
  compare caminhos (`git ls-tree -r --name-only upstream/develop`) e hashes
  (`git ls-tree -r upstream/develop`) com os arquivos movidos.

Este documento registra uma verificação técnica, não é parecer jurídico. Antes de
vender ou distribuir o EIXO comercialmente, vale uma revisão por advogado.
