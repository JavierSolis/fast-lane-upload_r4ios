#!/usr/bin/env bash
# Prende o apaga la validacion de version del login de r4-ios (build setting
# APP_VERSION_CHECK_ENABLED del target r4-ios en project.pbxproj).
#
# Uso (desde cualquier carpeta):
#   ~/Documents/proyectos/fast-lane-upload/scripts/validation_version_check.sh status
#   ~/Documents/proyectos/fast-lane-upload/scripts/validation_version_check.sh off dev
#   ~/Documents/proyectos/fast-lane-upload/scripts/validation_version_check.sh on  pro
#   ~/Documents/proyectos/fast-lane-upload/scripts/validation_version_check.sh off all
#
# Canales:
#   dev -> Debug + Release            (beta_dev archiva con Release)
#   pro -> Debug PRO + Release PRO    (beta_pro archiva con Release PRO)
#   all -> las cuatro
#
# Escribe en project.pbxproj: el cambio queda sin commitear, igual que el bump de
# version, y lo toma el siguiente beta_dev / beta_pro. Para volver a prender la
# validacion hay que correr "on" antes de la siguiente subida.
set -euo pipefail

PBXPROJ="${R4_IOS_PBXPROJ:-$HOME/Documents/proyectos/r4-mobile-suite/apps/r4-ios/r4-ios.xcodeproj/project.pbxproj}"

usage() {
  echo "Uso: $(basename "$0") status | on <dev|pro|all> | off <dev|pro|all>" >&2
  exit 2
}

[[ -f "$PBXPROJ" ]] || { echo "No existe $PBXPROJ" >&2; exit 1; }

action="${1:-}"
channel="${2:-}"

# Lista las configuraciones que tienen el flag y su valor. En el pbxproj el
# "name = ...;" de cada XCBuildConfiguration va despues de sus buildSettings,
# asi que el primer name que sigue al flag es el de su configuracion.
status() {
  perl -ne '
    if (/APP_VERSION_CHECK_ENABLED = (\w+);/) { $v = $1; next }
    if (defined $v && /^\s*name = "?([^";]+)"?;/) { printf "%-12s %s\n", $1, $v; undef $v }
  ' "$PBXPROJ"
}

case "$action" in
  status)
    status
    exit 0
    ;;
  on)  value="YES" ;;
  off) value="NO" ;;
  *)   usage ;;
esac

case "$channel" in
  dev) configs="Debug|Release" ;;
  pro) configs="Debug PRO|Release PRO" ;;
  all) configs="Debug|Release|Debug PRO|Release PRO" ;;
  *)   usage ;;
esac
expected=$(awk -F'|' '{print NF}' <<<"$configs")

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT

# Reescribe el bloque completo de cada configuracion pedida. Cuenta cuantas
# toco: si no coincide con lo esperado, no escribe nada.
changed=$(CONFIGS="$configs" VALUE="$value" perl -e '
  my %want = map { $_ => 1 } split /\|/, $ENV{CONFIGS};
  my ($buf, $hit, $count) = ("", 0, 0);
  open my $out, ">", $ARGV[1] or die;
  open my $in, "<", $ARGV[0] or die;
  while (my $line = <$in>) {
    if ($line =~ /APP_VERSION_CHECK_ENABLED = \w+;/) { $buf = $line; $hit = 1; next }
    if ($hit) {
      $buf .= $line;
      if ($line =~ /^\s*name = "?([^";]+)"?;/) {
        if ($want{$1}) { $buf =~ s/APP_VERSION_CHECK_ENABLED = \w+;/APP_VERSION_CHECK_ENABLED = $ENV{VALUE};/; $count++ }
        print $out $buf; ($buf, $hit) = ("", 0);
      }
      next;
    }
    print $out $line;
  }
  print $out $buf;
  close $out;
  print $count;
' "$PBXPROJ" "$tmp")

if [[ "$changed" != "$expected" ]]; then
  echo "Se esperaban $expected configuraciones y se encontraron $changed. No se modifico nada." >&2
  exit 1
fi

cat "$tmp" > "$PBXPROJ"
echo "APP_VERSION_CHECK_ENABLED = $value en canal $channel."
status
