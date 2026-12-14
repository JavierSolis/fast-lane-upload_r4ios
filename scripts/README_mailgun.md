# Envío de correo con Mailgun (plan free, sin dominio propio)

Script: `scripts/send_email_mailgun.sh`. Standalone, no es un lane de Fastfile — se corre a demanda desde terminal.

## Datos que necesita

Completar en `fastlane/.env` (mismo archivo que usa Fastfile, nunca se versiona):

```
MAILGUN_API_KEY=
MAILGUN_DOMAIN=
```

### 1. Conseguir el `MAILGUN_API_KEY`

1. Entrar a https://app.mailgun.com/ (crear cuenta si no existe todavía).
2. En el menú lateral: **Sending → Overview**, o directo a **Settings → API Keys**.
3. Copiar la **Private API key** (empieza con `key-...`). Esa es la que va en `MAILGUN_API_KEY`.

### 2. Conseguir el `MAILGUN_DOMAIN` (sandbox, gratis)

Mailgun crea uno automáticamente al abrir la cuenta, con formato
`sandboxXXXXXXXXXXXXXXXXXXXXXXXXXXXX.mailgun.org`.

1. En el dashboard: **Sending → Domains**.
2. Copiar el dominio que empieza con `sandbox...`. Ese va en `MAILGUN_DOMAIN`.

No hace falta comprar ni verificar un dominio propio para probar — el sandbox alcanza para enviar.

### 3. Autorizar destinatarios (obligatorio en el plan free)

Con sandbox domain, Mailgun SOLO deja enviar a direcciones que estén en la lista de
"authorized recipients" de la cuenta (máximo 5), y cada una tiene que confirmar un
correo de verificación antes de poder recibir nada.

Pasos:

1. Dashboard → **Sending → Overview**, sección "Authorized Recipients" → agregar el correo.
   O por API:
   ```
   curl -X POST "https://api.mailgun.net/v5/sandbox/auth_recipients?email=destino@ejemplo.com" \
     --user "api:TU_API_KEY"
   ```
2. Revisar la bandeja de ese correo y hacer clic en el link de verificación que manda Mailgun.
3. Recién ahí ese correo puede recibir mensajes del sandbox.

Si se intenta mandar a un correo no autorizado, Mailgun responde error (no HTTP 200) y el
script lo marca en la salida.

## Uso del script

```bash
./scripts/send_email_mailgun.sh --to destino@ejemplo.com --subject "Asunto" --text "Cuerpo del mensaje"
```

Opcional `--html "<b>cuerpo</b>"` en vez de `--text`, y `--from "Nombre <algo@tu-sandbox.mailgun.org>"`
si no se quiere el remitente por defecto (`postmaster@$MAILGUN_DOMAIN`).

## Límites del plan free a tener en cuenta

- Volumen mensual limitado (varía según el plan vigente en la cuenta — confirmar en
  Billing dentro del dashboard).
- Solo puede enviar a los destinatarios autorizados del punto 3, nunca a cualquier correo.
- El remitente queda fijo al dominio sandbox — no se puede poner un `@renta4.pe` real sin
  verificar un dominio propio en Mailgun (eso ya no es gratis/instantáneo).
