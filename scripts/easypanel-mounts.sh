#!/usr/bin/env bash
# Mostra o que é preciso para as pastas persistentes de uma instância do Mautic
# no EasyPanel, já com os caminhos finais. Só imprime: não cria nada nem se
# conecta ao servidor. Guia: docs/easypanel-montagens.md
set -euo pipefail

if [ $# -ne 1 ] || ! [[ "$1" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
  echo "Uso: scripts/easypanel-mounts.sh <instancia>" >&2
  echo "Só minúsculas, números e hífens, sem -web/-cron/-worker. Ex.: mautic-cliente-dev" >&2
  exit 2
fi
if [[ "$1" =~ ^(.+)-(web|cron|worker)$ ]]; then
  name="${BASH_REMATCH[1]}"
  [[ "$name" =~ ^(.+)-[0-9]{2}$ ]] && name="${BASH_REMATCH[1]}"
  echo "Use o nome da instância, sem o papel: $name (as pastas são as mesmas nos três serviços)." >&2
  exit 2
fi

base="/etc/easypanel/$1"
dirs="$base/config $base/files $base/images $base/assets"

cat <<OUT
1) Terminal do servidor EasyPanel (root), uma vez por instância:

mkdir -p $dirs
chown 33:33 $dirs
chmod 770 $dirs
ls -ldn $dirs

2) Montagens (Bind Mount), iguais nos três serviços:

$base/config  =>  /var/www/html/config
$base/files   =>  /var/www/html/media/files
$base/images  =>  /var/www/html/media/images
$base/assets  =>  /var/www/html/media/assets

3) Serviços e campo "Comando":

$1-00-web     (vazio: usa o da imagem)
$1-01-cron    /usr/local/bin/entrypoint.sh cron
$1-02-worker  /usr/local/bin/entrypoint.sh worker
OUT
