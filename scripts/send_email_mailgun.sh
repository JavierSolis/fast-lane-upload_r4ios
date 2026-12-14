#!/usr/bin/env bash
#
# send_email_mailgun.sh — envío de correo puntual vía la API de Mailgun.
#
# Script standalone, sin lane de Fastlane: se corre a demanda desde terminal,
# no engancha a beta_dev/beta_pro. Pensado para el plan free de Mailgun con
# sandbox domain (sin dominio propio verificado), que exige que cada
# destinatario esté en la lista de "authorized recipients" de la cuenta y ya
# haya confirmado el link de verificación que Mailgun le manda.
#
# Uso:
#   ./scripts/send_email_mailgun.sh --to correo@destino.com --subject "Asunto" --text "Cuerpo del mensaje"
#
# Opcional:
#   --from   "Nombre <algo@tu-sandbox.mailgun.org>"  (default: postmaster@$MAILGUN_DOMAIN)
#   --html   cuerpo en HTML en vez de texto plano
#
# Requiere en fastlane/.env (mismo archivo que usa Fastfile, nunca versionado):
#   MAILGUN_API_KEY=key-xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
#   MAILGUN_DOMAIN=sandboxXXXXXXXXXXXXXXXXXXXXXXXXXXXX.mailgun.org
#
# Ver pasos exactos para conseguir esos dos valores y autorizar destinatarios
# en scripts/README_mailgun.md.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/../fastlane/.env"

if [[ -f "$ENV_FILE" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "$ENV_FILE"
  set +a
fi

TO=""
SUBJECT=""
BODY=""
BODY_FIELD="text"
FROM=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --to) TO="$2"; shift 2 ;;
    --subject) SUBJECT="$2"; shift 2 ;;
    --text) BODY="$2"; BODY_FIELD="text"; shift 2 ;;
    --html) BODY="$2"; BODY_FIELD="html"; shift 2 ;;
    --from) FROM="$2"; shift 2 ;;
    *) echo "Argumento desconocido: $1" >&2; exit 1 ;;
  esac
done

if [[ -z "${MAILGUN_API_KEY:-}" || -z "${MAILGUN_DOMAIN:-}" ]]; then
  echo "Faltan MAILGUN_API_KEY y/o MAILGUN_DOMAIN en fastlane/.env" >&2
  echo "Ver scripts/README_mailgun.md para conseguirlos." >&2
  exit 1
fi

if [[ -z "$TO" || -z "$SUBJECT" || -z "$BODY" ]]; then
  echo "Uso: $0 --to correo@destino.com --subject \"Asunto\" --text \"Cuerpo\"" >&2
  exit 1
fi

FROM="${FROM:-Renta4 <postmaster@$MAILGUN_DOMAIN>}"

response=$(curl -s -w "\n%{http_code}" --user "api:$MAILGUN_API_KEY" \
  "https://api.mailgun.net/v3/$MAILGUN_DOMAIN/messages" \
  -F from="$FROM" \
  -F to="$TO" \
  -F subject="$SUBJECT" \
  -F "$BODY_FIELD=$BODY")

http_code=$(echo "$response" | tail -n1)
body=$(echo "$response" | sed '$d')

echo "$body"

if [[ "$http_code" != "200" ]]; then
  echo "Mailgun respondió HTTP $http_code — revisá que \"$TO\" esté en los authorized recipients." >&2
  exit 1
fi
