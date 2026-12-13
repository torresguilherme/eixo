# Política de segurança

O EIXO é um projeto de código aberto e leva a segurança a sério. Se você
encontrou uma vulnerabilidade em uma instalação do EIXO, agradecemos o aviso e
vamos trabalhar com você para entender e corrigir o problema.

## Como relatar uma vulnerabilidade

Use os [avisos de segurança do GitHub](https://github.com/torresguilherme/eixo/security/advisories/new)
para relatar de forma privada. O relato fica visível apenas para o mantenedor
até que a correção seja publicada.

**Não abra uma issue pública nem publique o problema em redes sociais** antes de
combinarmos um prazo para a correção. Assim protegemos quem já usa o sistema.

Descreva, se possível:

- o que aconteceu e em qual tela/endpoint;
- o passo a passo para reproduzir;
- o impacto que você imagina (o que um atacante conseguiria fazer);
- a versão do EIXO (veja o `CHANGELOG.md`) e como a instalação está no ar
  (Docker, VPS, etc.).

## Versões com suporte

| Versão | Suporte |
| --- | --- |
| Última release | ✅ |
| Releases anteriores | ❌ |

Correções de segurança saem na release seguinte. Recomendamos manter a
instalação atualizada (veja `docs/DEPLOY_VPS.md`).

## Vulnerabilidades de interesse

Categorias que tratamos como prioritárias:

- Execução remota de comando
- Injeção de SQL
- Bypass de autenticação
- Escalada de privilégio
- Cross-site scripting (XSS)
- Ações administrativas sem autorização
- CSRF
- Exposição de dados entre contas (isolamento entre contas)

## Fora de escopo

Salvo exceções justificadas, consideramos fora de escopo:

- Cabeçalhos de segurança HTTP ausentes
- SPF/DKIM ausentes ou incompletos
- Relatórios gerados por ferramentas ou scanners automáticos
- Ataques teóricos sem prova de exploração
- Engenharia social
- Reflected file download
- Ataques físicos
- Algoritmos ou protocolos fracos de SSL/TLS/SSH
- Ataques que exigem acesso físico ao dispositivo ou um dispositivo/rede já
  comprometidos
- Ataques de negação de serviço (DoS) e de força bruta
- DNSSEC

Em caso de dúvida sobre o escopo, abra um
[aviso de segurança](https://github.com/torresguilherme/eixo/security/advisories/new)
e conversamos.

## Teste em produção

Não faça testes contra instalações que não sejam suas. Use uma instalação
própria (Docker ou VPS) para validar seu relato.

## Agradecimentos

Obrigado por ajudar a manter o EIXO e quem o usa em segurança. 🙇
