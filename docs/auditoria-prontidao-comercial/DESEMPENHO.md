# Desempenho no laboratório

Chromium headless 1440 × 900. Três contas sintéticas com Postgres 16/Redis 7 e CPU compartilhada no Windows/Docker. Foram inseridos registros mínimos, sem catálogos extensos, anexos, históricos longos, rede móvel ou dependências externas. Cada combinação de tela e volume teve sete carregamentos consecutivos, 126 amostras. Para tela, do início da navegação até o estado networkidle, com 500 ms padrão desse estado subtraídos. A métrica aproxima a janela de requisições iniciais, não mede LCP nem comprova disponibilidade de cada controle. Inclui aquecimento do cache, e não houve amostras suficientes para publicar p95 estável.

| Volume | Contatos | Negociações | Conversas | Login até atalho do Início, uma amostra |
| --- | ---: | ---: | ---: | ---: |
| Pequeno | 100 | 30 | 50 | 2.327 ms |
| Intermediário | 3.000 | 1.500 | 400 | 1.941 ms |
| Maior | 10.000 | 5.000 | 2.000 | 2.002 ms |

| Tela | Pequeno mediana / máximo | Intermediário mediana / máximo | Maior mediana / máximo |
| --- | ---: | ---: | ---: |
| Conversas, lista | 566 / 1.127 ms | 556 / 1.142 ms | 760 / 1.053 ms |
| Contatos | 671 / 727 ms | 614 / 712 ms | 832 / 987 ms |
| Funil | 705 / 1.242 ms | 2.364 / 5.041 ms | 4.275 / 7.606 ms |
| Financeiro | 556 / 988 ms | 787 / 1.144 ms | 900 / 1.947 ms |
| Propostas | 440 / 706 ms | 555 / 600 ms | 645 / 999 ms |
| Relatórios | 881 / 1.376 ms | 770 / 1.139 ms | 993 / 1.804 ms |

Foram observadas de 46 a 70 requisições por carregamento e heap JS de 24 a 84 MiB por leitura do Chrome DevTools Protocol. Zero exceções JavaScript da página e zero respostas HTTP acima de 399 nessa amostra; erros de conexão sem resposta e logs de console não estão nesse contador. Uma amostra de memória do contêiner capturou aproximadamente 561 MiB no web, 563 MiB no worker, 221 MiB no Postgres. O funil aumenta cerca de seis vezes na mediana do menor para o maior cenário. Uma inspeção posterior deve dividir custo de consulta, payload e renderização antes de reduzir trabalho relevante.

Pendentes: abrir uma conversa existente e medir interação, busca e filtro, cadastro, latência por ação, acessos concorrentes, planos de consulta, memória prolongada e comportamento sob perda de rede. Nenhuma carga foi gerada na VPS. [Amostras numéricas](desempenho.json).
