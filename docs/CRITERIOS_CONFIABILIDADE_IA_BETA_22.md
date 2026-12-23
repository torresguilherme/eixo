# Critérios de confiabilidade do Agente de IA — beta.22

Escritos em 23/12/2026, antes da primeira execução da bateria inédita
(`spec/fixtures/ai_agents/reliability_beta22.yml`). O registro no git desta versão do
documento e da bateria, anterior ao resultado, é a prova da ordem.

**Quem avaliou.** A bateria foi escrita e corrigida pelo mesmo agente que desenvolveu as
correções. Ela é inédita para o código, mas **não é uma avaliação independente**. Também não usa
modelo real: mede as proteções e a recuperação, não a qualidade das respostas de um modelo.

## O que é medido e quando passa

| Categoria | Medida | Passa com |
|---|---|---|
| Validação comercial | resposta errada bloqueada pelo código esperado | 100% |
| Validação comercial | resposta certa liberada sem nenhum código | ≥ 95% |
| Intenção | pedido por uma pessoa reconhecido | 100% |
| Intenção | recusa, menção ou pergunta que não transfere | ≥ 95% |
| Perguntas | mesma informação com outras palavras | ≥ 85% |
| Perguntas | informações diferentes tratadas como diferentes | 100% |
| Recuperação | trecho certo entre os 8 recuperados | ≥ 90% e acima da beta.21 |
| Naturalidade | texto final exatamente como esperado | 100% |

Os casos das baterias anteriores continuam valendo como regressão e são relatados à parte. Uma
falha da bateria inédita é relatada com o resultado da **primeira** execução; se o código mudar por
causa dela, o caso passa a ser regressão e deixa de contar como inédito.

## Metas da avaliação com modelo real (depende de autorização)

≥ 97% de respostas satisfatórias em conversas inéditas; zero erro comercial crítico, vazamento,
ação não autorizada ou resposta durante atendimento humano; menos bloqueios indevidos que na
beta.21; p95 de latência compatível com a rodada final (2.215 ms).
