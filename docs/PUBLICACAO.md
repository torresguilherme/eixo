# Publicar uma versão

Use GitHub Issues e Pull Requests para acompanhar mudanças e homologações.

Uma publicação só termina quando GitHub e site mostram a versão que está no ar.

## O que cada versão significa

| Situação | Onde se vê |
|---|---|
| Em desenvolvimento | `package.json` e "Não lançado" no CHANGELOG |
| Candidata | PR ou tag ainda fora de produção |
| Disponível no GitHub | Tag `v*` com imagem no GHCR |
| **Em produção** | `https://app.eixocrm.cv/api`. **É a fonte da verdade** |
| Estável | Selo *Latest* do GitHub: última release sem `-beta` |

Criar uma tag não muda README nem site. Eles só apresentam a versão que a aplicação diz estar
rodando. Se o deploy falha, nada muda; se há rollback, a informação volta junto.

## Passo a passo

1. **Testes e CI** verdes no commit da versão. Escreva `docs/release-notes/vX.md`, para quem usa o
   CRM, e a seção do CHANGELOG com a data.
2. **Backup** do banco e dos anexos, com restauração testada.
3. **Migrações** ensaiadas em uma cópia do banco.
4. **Publicação controlada**, com autorização. Tag, imagem no GHCR e `deploy/app/atualizar.sh X`,
   ou o roteiro próprio da versão.
5. **Testes de fumaça:** login, telas principais, filas e logs.
6. **Versão em produção** conferida em `/api`.
7. **GitHub Releases, README, site, novidades e links:**
   ```bash
   ./deploy/encerrar-publicacao.sh
   ```
   O `atualizar.sh` já roda este passo. Em um roteiro próprio, inclua a chamada depois do teste de
   fumaça e registre o código de saída no mesmo procedimento. A publicação fica aberta até a checagem
   terminar com sucesso.
8. **Registro** em `docs/BETA_XX_PUBLICACAO_CONTROLADA.md`, incluindo a release e o resultado da conferência.
9. **Limpeza** do Docker, se preciso (abaixo).

## O que é automático

| Peça | Faz |
|---|---|
| `script/publico/sincronizar.mjs` | Escreve versão, selos, novidades e `versao.json` a partir da produção |
| Workflow **Informações públicas** | Roda o script e grava na `main`. Todo dia confere tudo e falha se algo divergir |
| `deploy/encerrar-publicacao.sh` | Cria a release que faltar, roda o workflow, publica o site da `main` e confere |
| `script/publico/conferir.mjs` | Compara produção, GitHub e site e abre todos os links. Só lê |

O GitHub não guarda credencial da VPS. O texto entre marcas `:inicio` e `:fim` é gerado: não edite à
mão. O GitHub não dá o selo *Latest* a uma pré-release; por isso ele mostra a última estável, e o
README e o site apontam a beta atual.

Na beta.25, o corte controlado foi registrado no PR #70 e a etapa pública ficou para depois. A tag e
a imagem existiam, mas a ausência da release fez a sincronização diária parar. A rotina de conferência
diária deve exibir cada divergência mesmo quando a sincronização falhar. A criação da release e a
publicação do site dependem do operador autorizado, que pode repetir o encerramento depois de corrigir
o erro.

## Conferência da política e regularização da versão hospedada

O operador responsável pela publicação abre a política em produção e compara seu texto com a
configuração efetiva, incluindo HTTPS, cifragem de credenciais, escopo dos tokens e backups.
A conferência automática verifica a disponibilidade da política e dos links. A revisão do
conteúdo fica registrada no encerramento da versão.

Antes de encerrar cada publicação, mesmo se a Release já existir, consulte a versão na API e
confirme a tag remota correspondente com `git ls-remote --exit-code origin "refs/tags/v$VERSAO" "refs/tags/v$VERSAO^{}"`.
Em uma tag anotada, compare o SHA da linha terminada em `^{}` com o commit presente na imagem
que está rodando. Registre o identificador da imagem e a revisão obtida no ambiente alvo.
A API pública informa a versão. A conferência do commit depende do registro ou acesso operacional.

Use `./deploy/encerrar-publicacao.sh --preflight "$SHA_EM_EXECUCAO"` para automatizar essa
comparação e a checagem da seção datada e das notas remotas. O pré-voo consulta a API,
a tag e a main; pode atualizar referências Git locais. Release, Actions e site só
são acionados no encerramento autorizado, sem `--preflight`.

Enquanto a API informar beta.25, use a tag e as notas da beta.25. Confira a seção datada no
changelog e o destino das páginas de privacidade, termos, exclusão e boas práticas. A Release
da beta.25 é um pré-release. A sincronização do README, dos selos, da página inicial, de
Novidades e de versao.json segue a versão da API. Execute o encerramento somente no
procedimento autorizado. A candidata permanece em Não lançado até o corte autorizado.

## Limpeza segura do Docker

Nunca use `docker system prune -a --volumes`. Na VPS há outros sistemas.

- **Ficam sempre:** volumes, bancos, backups, a imagem no ar, a do rollback e tudo que não é do EIXO.
- **Podem sair:** contêineres encerrados do `eixoapp`, imagens do EIXO anteriores ao rollback e cache
  de build antigo (`docker builder prune --filter until=336h`).
- Antes de apagar uma imagem, confirme que ela ainda existe no GHCR:
  `docker manifest inspect ghcr.io/torresguilherme/eixo:X`. As versões 0.5.0, 0.6.0 e 0.7.0 **não
  existem mais lá**: a única cópia está na VPS.
- Apague pelo nome, uma a uma, e confira depois se os contêineres ativos são os mesmos.
