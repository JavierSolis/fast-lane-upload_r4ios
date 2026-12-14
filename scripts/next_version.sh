#!/usr/bin/env bash
# Uso (desde cualquier carpeta):
#   ~/Documents/proyectos/fast-lane-upload/scripts/next_version.sh [--json | --env | --selftest]
# Prepara rbenv y bundler, y corre next_version.rb. La unica salida a stdout son los
# datos pedidos, asi otro paso de un pipeline puede capturarla directo.
set -euo pipefail

cd "$(dirname "$0")/.."
export PATH="$HOME/.rbenv/bin:$PATH"
eval "$(rbenv init - bash)"

# Sin entrada: si falta la sesion, spaceship falla rapido en vez de pedir 2FA.
exec bundle exec ruby scripts/next_version.rb "$@" < /dev/null
