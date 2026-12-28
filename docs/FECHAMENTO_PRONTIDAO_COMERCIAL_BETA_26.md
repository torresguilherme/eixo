

### Playwright e matriz final

Os **34 cenários distintos do Playwright** passaram na imagem `5a9e35c453`. Os resultados estão
em `playwright-essential.json` e `playwright-group-*.json` no diretório da seção N. A primeira
execução pulou o vendedor por faltar a fixture no ambiente novo. A repetição em proxy compartilhado
recebeu a proteção de excesso de tentativas de login. Em proxies de loopback separados, com o mesmo
limite de login, passaram o vendedor, as listas, os controles, as visões salvas do CRM, login,
onboarding, criação de inbox e as telas da Secretária. Os proxies temporários foram removidos após
o ensaio. A bancada da candidata permanece disponível na porta 34983.

| Resultado | Ações |
| --- | ---: |
| Aprovada | 39 |
| Aprovada com ressalvas | 80 |
| Reprovada | 2 |
| Não executada nesta rodada | 37 |
| Dependente de integração externa | 10 |
| Temporariamente indisponível | 2 |
| Total | 170 |

- **Classificação** 170/170 (100%). **Execução total ou parcial nesta rodada** 121/170 (71,2%).
  **Aprovação integral** 39/121 (32,2%). **Aprovação com as ressalvas incluídas** 119/121 (98,3%).
  A união com a beta.25 cobre 157/170 (92,4%), incluindo as ações com execução parcial.
- Das **13 sem nenhuma execução registrada**, dez dependem de integração externa, uma é experimental
  indisponível. As duas restantes são a jornada integrada de transferência humana, pausa e
  consentimento no Salesbot e o ensaio de acessibilidade com zoom, tela física e leitor de tela.
  Os limites de escopo por ação estão na [matriz consolidada](auditoria-prontidao-comercial/MATRIZ_BETA_26.csv).
- Na massa com 10.000 contatos e 2.000 conversas, dois atendentes completaram seis leituras
  simultâneas em 1,8 s e registraram duas notas privadas concorrentes na mesma conversa.
  Outra conversa fictícia reteve as duas entradas consecutivas de insatisfação e uma nota privada
  do atendente. A amostra é da API e não fornece p95, capacidade de produção ou medição de clique.
- As duas reprovações são públicas. O site e o README ainda apontam à beta.21, e a Release
  beta.25 continua ausente na API do GitHub. A tag anotada `v0.8.0-beta.25` foi lida no remoto e
  aponta para `b0744f152f9f64fba565c04aed9ea53f6ad0f44c`. A página pública de boas práticas
  respondeu 404. [Procedimento de regularização](PUBLICACAO.md).

| Prioridade | Situação final |
| --- | --- |
| P0 | Zero demonstrados nos ensaios. |
| P1 | SMTP do piloto sem entrega homologada, política pública divergente do registro de cifra, avisos de PDF e Nokogiri na beta.25, redação Pix no ingress/APM e aceite operacional de recuperação no ambiente piloto. |
| P2 | Regularização pública da release e dos links, cobertura incompleta do funil em volume maior, limite de login por IP compartilhado, lacunas da matriz e instabilidade temporal observada no RSpec. |
| P3 | Zero novos confirmados. |

### Parecer e retomada

Usando os pesos da seção K, a melhora em segurança e privacidade de **5,5 para 6,0** na candidata
reflete os leitores corrigidos e a fronteira financeira verificada. O restante conserva os valores
daquela tabela. O total ponderado é **6,34/10**, exibido como **6,3/10**. A beta.25 publicada
conserva **5,9/10**. A amostra de carga é curta e a nota de desempenho permanece 6,0.

| Decisão | Beta.25 publicada | Beta.26 candidata local |
| --- | --- | --- |
| Divulgação institucional | Pendente de regularização da release, README, site, changelog e política. | Pendente de publicação autorizada e conferência da versão no ar. |
| Demonstrações | Sim, em laboratório fictício e com roteiro assistido. | Sim, com a imagem desta seção, dados fictícios, Pix simulados e IA pausada. |
| Piloto acompanhado | Pendente. | Pendente de relay autorizado, CI remota e aceite do ingress e do plano de recuperação do ambiente piloto. |
| Cadastro público | Fechado. | Fechado, com equivalência temporal e entrega SMTP real pendentes. |
| Uso comercial sem acompanhamento | Pendente. | Pendente. |
| Versão 1.0 | Pendente. | Pendente. |

**Retomada.** Branch `audit/prontidao-comercial-eixo-20261226`, worktree `eixo-auditoria-comercial`.
A imagem da seção N é o pacote de demonstração isolado. Commits posteriores a `5a9e35c453` nesta
branch atualizam documentação e matriz. Logs do build, estados de banco, Redis e Sidekiq,
incluindo o teste de rollback, estão em `%TEMP%/eixo-b26-c25/`. Reutilizar o ticket Linear
confirmado para abrir PR em rascunho e obter a CI do head apresentado. Regularizar a beta.25
publicada na etapa autorizada. Executar o mesmo roteiro após qualquer futuro corte ou rollback.
