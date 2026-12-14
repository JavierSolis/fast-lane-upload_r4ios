#!/usr/bin/env bash
# Uso (desde cualquier carpeta):
#   ~/Documents/proyectos/fast-lane-upload/scripts/check_release.sh [dev:0.6.64] [pro:0.6.65]
#   ~/Documents/proyectos/fast-lane-upload/scripts/check_release.sh --auth   # renueva la sesion de Apple (pide 2FA)
# Prepara rbenv y bundler, y corre check_release.rb desde la raiz del proyecto.
set -euo pipefail

cd "$(dirname "$0")/.."
export PATH="$HOME/.rbenv/bin:$PATH"
eval "$(rbenv init - bash)"

# Login interactivo: pide el codigo 2FA solo si Apple lo exige y deja la sesion en
# ~/.fastlane/spaceship, que es de donde la leen este script y los lanes. No se usa
# "fastlane spaceauth" porque siempre imprime la cookie en pantalla (esta pensado
# para exportarla a FASTLANE_SESSION en CI) y pregunta por el portapapeles.
if [[ "${1:-}" == "--auth" ]]; then
  exec bundle exec ruby -e '
    require "dotenv"; Dotenv.load("fastlane/.env")
    require "spaceship"
    Spaceship::Tunes.login(ENV["APPLE_ID"])
    puts "Sesion de App Store Connect vigente."
  '
fi

# Sin entrada: si falta la sesion, spaceship falla rapido en vez de quedarse
# esperando un codigo 2FA.
exec bundle exec ruby scripts/check_release.rb "$@" < /dev/null
