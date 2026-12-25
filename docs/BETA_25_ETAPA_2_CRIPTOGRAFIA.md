# Beta.25: checklist para ativar a criptografia

**Não ativada.** Depende de nova autorização. Como funciona, e o que é cifrado, está em
[CRIPTOGRAFIA_CREDENCIAIS.md](CRIPTOGRAFIA_CREDENCIAIS.md).

A ativação reinicia o app e leva poucos minutos. Rode os comandos no Git Bash, na raiz do repositório.

## 1. Antes: tudo precisa estar marcado

- [ ] **Estabilidade.** Beta.25 no ar há pelo menos três dias, sem rollback, sem reinício inesperado e com
      filas, *retry* e *dead* em zero.
- [ ] **Canais funcionando.** WhatsApp e Instagram recebem e enviam. Se um canal já estiver com problema, resolva
      antes: depois fica difícil saber a causa.
- [ ] **Backup novo**, do dia, com restauração testada. Os anteriores têm credenciais em texto.
- [ ] **Chaves fora da VPS.** O servidor já tem as três chaves. Copie antes de ativar:

      ./deploy/app/criptografar.sh --copiar-chaves chaves-eixo.txt

      Guarde num cofre de senhas, separado dos backups, e apague o arquivo do computador.
- [ ] **Recuperação das chaves testada.** Recupere-as do cofre e confira se são iguais às do servidor. Uma cópia
      que ninguém tentou abrir não conta.
- [ ] **Ensaio numa cópia do banco**, com as chaves recuperadas do cofre: cifrar, ler, decifrar e abrir com a beta.21.
- [ ] **Situação atual** conferida. Só conta, não muda nada. `unreadable` precisa ser 0:

      ./deploy/app/criptografar.sh --situacao

- [ ] **Horário** de pouco movimento e autorização registrada.

## 2. Ativar

```bash
./deploy/app/criptografar.sh
```

O script faz outro backup, liga a opção, reinicia, cifra e termina com erro se restar algo em texto. Se parar no
meio, pode ser repetido: ele continua de onde estava.

## 3. Validar

- [ ] `--situacao` mostra `plain=0` e `unreadable=0`.
- [ ] As credenciais lidas pelo sistema são as mesmas de antes. Compare os resumos, nunca os valores.
- [ ] A conexão do WhatsApp aparece como ativa em **Conexão e envios**.
- [ ] Uma mensagem de teste por canal, **com autorização**, recebida e enviada.
- [ ] Nenhum erro `ActiveRecord::Encryption` nos registros, e filas em zero.
- [ ] Um `pg_dump` novo não contém credenciais de canais em texto.
- [ ] IA ainda em pausa.

## 4. Se algo falhar

```bash
./deploy/app/atualizar.sh --voltar
```

O comando desliga a opção, abre as credenciais e só então volta para a beta.21. **Não troque a imagem à mão**: no
ensaio, 19 de 25 credenciais ficaram ilegíveis para a beta.21.

- Para ficar na beta.25 sem criptografia, desligue `ENCRYPT_CHANNEL_CREDENTIALS` no `.env`, aplique com
  `./deploy/app/atualizar.sh` e rode `rails credentials:decrypt`.
- Não apague nem troque as chaves do `.env`, mesmo depois de voltar.
- Com as chaves perdidas, os canais precisam ser reconectados.

## 5. Depois

- [ ] **Política de privacidade:** trocar o trecho sobre a implantação pela afirmação de que os tokens dos canais
      ficam criptografados, atualizar a data e publicar o site.
- [ ] Apagar os backups antigos com credenciais em texto, com autorização, depois de confirmar os novos.
- [ ] Registrar data, contagens e resultado em
      [BETA_25_PUBLICACAO_CONTROLADA.md](BETA_25_PUBLICACAO_CONTROLADA.md).

Continuam em texto mesmo depois da ativação: os tokens de API das pessoas e o token do aviso de Pix.
