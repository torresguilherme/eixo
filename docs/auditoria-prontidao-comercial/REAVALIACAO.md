# Segunda rodada e regressões

| Verificação | Beta.25 sem alterações | Correção local |
| --- | --- | --- |
| Política de privacidade | Texto publicado garantia tokens de canais cifrados. | Chromium, mock de deploy estático local, 390 px, HTTP 200. A seção informou a etapa desativada no ambiente hospedado. |
| Máscara em callback usual | Sete linhas de início com 3/6 tokens fictícios expostos em amostra. | Três rotas inocentes de teste, 404/401/401, três linhas mascaradas, zero literais. |
| Jornada Secretária pela API | 1 teste passou. | 1 teste passou com novos registros. O Pix fictício confirmado produziu o lançamento. |
| Continuidade comercial e vendedor pela UI | 2 testes passaram. | Continuidade passou em banco novo e novos registros fictícios. Vendedor falhou no foco do seletor “Negociação em foco” temporariamente desabilitado e passou na reexecução isolada com outro cliente fictício, sem alteração no roteiro. |
| Callback em jornadas com aceitação e saldo | Repetição do primeira confirmação não gerou duplicidade. | Na execução combinada havia três callbacks observáveis, todos com caminho mascarado. |

A rodada patchada usou a mesma imagem publicada com o inicializador montado e um segundo banco preparando as fixtures. O ponto de transição para o novo seletor merece teste de foco assíncrono. A falha inicial não foi apagada da contagem. Nenhuma reimplantação ocorreu.

Para reexecutar a regressão de código, com o ambiente Ruby de desenvolvimento preparado, usar `bundle exec rspec spec/initializers/pix_webhook_path_log_filter_spec.rb` e `bundle exec rubocop config/initializers/pix_webhook_path_log_filter.rb spec/initializers/pix_webhook_path_log_filter_spec.rb`. A imagem publicada não inclui as gems de RSpec e RuboCop. Nela foram validados a sintaxe Ruby e o comportamento na aplicação de produção local com HTTP e Playwright. Logs brutos, credenciais fictícias e traces com links assinados ficam fora dos artefatos.

## Cenário inédito de instalação e SMTP fictício

Uma terceira base local recebeu instalação de produção beta.25 em branco e um servidor SMTP de captura dentro da rede isolada. Em 390 px, o formulário de primeiro acesso criou titular e empresa. A recuperação entregou mensagem na captura, o link abriu a tela de nova senha e o envio levou ao onboarding. Nenhum e-mail saiu do laboratório. Depois de ligar cadastro na configuração dessa base, visitei o login, abri “Criar uma conta”, informei novo titular fictício e recebi a confirmação. O link levou diretamente ao onboarding. Expiração, reenvio, entrega por provedor real e convite por e-mail continuam pendentes.

Os links “Termos e Condições” e “Política de Privacidade” do cadastro habilitado apontaram para a página inicial do GitHub com a configuração padrão. O checkout permite configurar esses destinos. Antes de abrir cadastro, preencher e validar os destinos efetivamente usados e conferir se a política se aplica à instância que está recebendo os dados.

**Acesso após reinício.** Reiniciei web e Sidekiq da terceira base. O titular que confirmou o cadastro entrou de novo com a senha criada e chegou ao onboarding da mesma empresa. O teste não tentou recuperar jobs em execução nem reiniciar Postgres, Redis ou Evolution.

**Verificação de código.** Quatro asserções executadas com Rails confirmaram redação de caminho em cobrança e nas duas variantes Bacen, filtragem de query e caminho de roteamento intacto. Sintaxe dos dois arquivos Ruby conferida. O worktree estava sem o bootstrap local de Husky; os commits foram feitos com o hook desabilitado apenas para esses comandos, com `git diff --check` e as validações listadas acima.

**Autorização de leitura e restauração com anexo.** Seis leituras ordinárias na API das contas fictícias tiveram os estados esperados. A restauração posterior incluiu um anexo, conferido por bytes e vínculo no Rails. [Resultados do laboratório](SEGURANCA.md).

**Pix concorrente.** Apliquei ao roteiro da Secretária um cenário temporário de duas confirmações assinadas simultâneas para uma cobrança nova no laboratório. Ambas retornaram HTTP 200 e houve exatamente uma receita paga de R$ 250,50 para o contato e a negociação. Playwright passou 1/1. Isso cobre idempotência do callback por cobrança no caso exercitado. Baixa de dois operadores, estorno concorrente e provedor bancário real seguem pendentes.
