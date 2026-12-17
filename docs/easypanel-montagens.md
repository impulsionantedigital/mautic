# Pastas e montagens no EasyPanel (a cada nova instância)

Faça isto **antes do primeiro deploy** de cada instância do Mautic. Cada instância tem três serviços (`web`, `cron` e `worker`) que compartilham **as mesmas quatro pastas** do servidor. As pastas são criadas uma vez por instância, não uma vez por serviço.

## Nomes

| O quê | Padrão | Exemplo |
|---|---|---|
| Instância | `<nome>` | `mautic-cliente-dev` |
| Serviços | `<nome>-00-web`, `<nome>-01-cron`, `<nome>-02-worker` | `mautic-cliente-dev-00-web` |
| Pastas no servidor | `/etc/easypanel/<nome>/{config,files,images,assets}` | `/etc/easypanel/mautic-cliente-dev/config` |

## 1. Criar as pastas no servidor

**Opção A: gerar tudo com os caminhos finais.** Na raiz do repositório, na sua máquina:

```bash
bash scripts/easypanel-mounts.sh mautic-cliente-dev
```

O script só imprime os comandos para o terminal do servidor, as montagens e o comando de cada serviço.

**Opção B: direto no servidor.** Mude só a primeira linha e cole o bloco no terminal do servidor EasyPanel, como `root`:

```bash
NOME=mautic-cliente-dev

for p in config files images assets; do
  d="/etc/easypanel/${NOME:?definir NOME}/$p"
  mkdir -p "$d" && chown 33:33 "$d" && chmod 770 "$d"
  ls -ldn "$d"
done
```

Cada linha do resultado deve começar com `drwxrwx---` e mostrar `33 33`. O `33` é o usuário `www-data` do container. Não use `777`: a pasta `config/` guarda a senha do banco.

## 2. Adicionar as montagens

Em **cada um dos três serviços**: Montagens → Adicionar Bind Mount, quatro vezes. Troque `<nome>` pelo nome da instância:

| Servidor | Container |
|---|---|
| `/etc/easypanel/<nome>/config` | `/var/www/html/config` |
| `/etc/easypanel/<nome>/files` | `/var/www/html/media/files` |
| `/etc/easypanel/<nome>/images` | `/var/www/html/media/images` |
| `/etc/easypanel/<nome>/assets` | `/var/www/html/media/assets` |

- Os caminhos são **iguais** na `web`, no `cron` e no `worker`. Não crie pastas por serviço (`<nome>-cron/...`): os arquivos enviados pela `web` não seriam vistos pelos outros.
- Não monte `/var/www/html/media` inteira: isso esconde arquivos gerados na imagem.

## 3. Comando de cada serviço

| Serviço | Campo "Comando" |
|---|---|
| `<nome>-00-web` | vazio (usa o da imagem) |
| `<nome>-01-cron` | `/usr/local/bin/entrypoint.sh cron` |
| `<nome>-02-worker` | `/usr/local/bin/entrypoint.sh worker` |

## 4. Deploy e verificação

1. Faça o deploy da `web` e espere ela terminar de subir. Só depois, o do `cron` e o do `worker`.
2. No servidor, `ls -l /etc/easypanel/<nome>/config` deve mostrar o `local.php`.
3. Para confirmar o compartilhamento, crie um arquivo no console da `web`:
   ```bash
   touch /var/www/html/media/files/teste-montagem
   ```
   Ele deve aparecer no console do `cron` e do `worker`:
   ```bash
   ls /var/www/html/media/files/teste-montagem
   ```
   No fim, apague em qualquer um deles: `rm /var/www/html/media/files/teste-montagem`.

## Instância que já usava outras pastas

As pastas novas começam vazias. **Antes** de trocar as montagens, copie o conteúdo das pastas antigas da `web`, que é onde estão os arquivos enviados. Exemplo para `files`; repita para `images`, `assets` e `config`, se esta já estava montada:

```bash
cp -a /caminho/antigo/files/. /etc/easypanel/<nome>/files/
chown -R 33:33 /etc/easypanel/<nome>/files
```

Se `config/` não estava montada, anote antes o que foi alterado em Configuration e salve de novo depois do deploy. Só apague as pastas antigas depois de confirmar que imagens e arquivos abrem.

## Se falhar

| Sintoma | Causa |
|---|---|
| `bind source path does not exist` | A pasta não existe no servidor: passo 1 |
| `Permission denied` em `config/` ou `media/` | Falta o `chown 33:33` ou o `chmod 770`: passo 1 |
| Arquivo existe na `web`, mas não no `cron`/`worker` | Os caminhos no servidor não são iguais nos três serviços: passo 2 |
| O que se salva em Configuration some no redeploy | Falta a montagem de `config/`, ou o `entrypoint.sh` sobrescreve o `local.php` |
