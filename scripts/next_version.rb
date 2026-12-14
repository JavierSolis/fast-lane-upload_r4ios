#!/usr/bin/env ruby
# Uso: scripts/next_version.sh [--json | --env | --selftest]
#
# Consulta las versiones subidas a TestFlight y calcula la siguiente sumando 1 al
# ULTIMO NUMERO tratado como entero (no como decimal): 0.6.9 -> 0.6.10, 0.6.99 -> 0.6.100.
# La "ultima" es la mayor por comparacion numerica, no la que Apple devuelve primero.
#
# Salida por defecto (clave=valor, una por linea):
#   last=0.6.133
#   next=0.6.134
#   channel=dev          # par -> dev (beta_dev), impar -> pro (beta_pro)
#   lane=beta_dev
#   group=Dev Interno
#
# --pair     VERSION_DEV y VERSION_PRO (PRO = Dev + 1), para escribir en $OUTPUT de un pipeline
#            --dev-var=NOMBRE / --pro-var=NOMBRE cambian el nombre de cada variable
# --json     una linea JSON con las mismas claves
# --env      NEXT_VERSION=..., NEXT_CHANNEL=..., NEXT_LANE=... listo para `eval` o $GITHUB_ENV
# --selftest corre los casos de la suma sin tocar la red

require "json"

APP_ID = "6778547821"

# Suma 1 al ultimo componente como entero. Los demas se dejan intactos.
def bump_patch(version)
  raise ArgumentError, "Version mal formada: #{version.inspect}" unless version =~ /\A\d+\.\d+\.\d+\z/
  major, minor, patch = version.split(".").map(&:to_i)
  "#{major}.#{minor}.#{patch + 1}"
end

# Clave de orden numerica: "0.6.100" > "0.6.99" (como string seria al reves).
def semver_key(version)
  version.to_s.split(".").map(&:to_i)
end

def channel_for(version)
  version.split(".").last.to_i.even? ? "dev" : "pro"
end

# Par de versiones para subir los dos canales en una corrida: Dev PAR y PRO IMPAR,
# con PRO = Dev + 1. Dev sale primero y PRO despues; si PRO quedara por debajo de Dev,
# el lane lo rechaza por "menor que la ultima subida". Si la ultima es par, se salta
# un impar en vez de invertir el orden.
def next_pair(last)
  dev = bump_patch(last)
  dev = bump_patch(dev) unless channel_for(dev) == "dev"
  { dev: dev, pro: bump_patch(dev) }
end

if ARGV.include?("--selftest")
  cases = {
    "0.0.0" => "0.0.1", "0.0.1" => "0.0.2", "0.0.9" => "0.0.10",
    "0.0.99" => "0.0.100", "0.6.133" => "0.6.134", "0.6.999" => "0.6.1000"
  }
  fails = cases.reject { |input, want| bump_patch(input) == want }
  order_ok = %w[0.0.9 0.0.10 0.0.100 0.0.2].max_by { |v| semver_key(v) } == "0.0.100"
  pairs = {
    "0.6.133" => { dev: "0.6.134", pro: "0.6.135" },
    "0.6.134" => { dev: "0.6.136", pro: "0.6.137" },
    "0.0.99" => { dev: "0.0.100", pro: "0.0.101" }
  }
  pair_fails = pairs.reject { |input, want| next_pair(input) == want }
  cases.each { |i, w| puts "#{i} + 0.0.1 = #{bump_patch(i)} (esperado #{w})" }
  pairs.each { |i, w| puts "par tras #{i}: #{next_pair(i)} (esperado #{w})" }
  puts "orden numerico (0.0.100 es el mayor): #{order_ok ? 'OK' : 'FALLA'}"
  if fails.empty? && order_ok && pair_fails.empty?
    puts "Selftest OK"
    exit 0
  end
  puts "Selftest FALLA"
  exit 1
end

require "dotenv"
require "spaceship"

Dotenv.load(File.expand_path("../fastlane/.env", __dir__))

apple_id = ENV["APPLE_ID"]
abort "Falta APPLE_ID en fastlane/.env" if apple_id.to_s.empty?

begin
  Spaceship::ConnectAPI.login(apple_id)
rescue StandardError => e
  abort "La sesion de App Store Connect no sirve (vencida o revocada). Renovarla con:\n\n" \
        "    #{File.expand_path(__dir__)}/check_release.sh --auth\n\n" \
        "Detalle: #{e.message.lines.first}"
end

versions = Spaceship::ConnectAPI::Build.all(app_id: APP_ID, limit: 200)
  .map(&:app_version).compact.uniq
  .select { |v| v =~ /\A\d+\.\d+\.\d+\z/ }
abort "No hay versiones subidas en App Store Connect." if versions.empty?

last = versions.max_by { |v| semver_key(v) }
nxt = bump_patch(last)
channel = channel_for(nxt)
lane = "beta_#{channel}"
group = channel == "dev" ? "Dev Interno" : "Qa-PRO"

if ARGV.include?("--pair")
  # Formato CLAVE=valor para `>> "$OUTPUT"` en un pipeline: los jobs siguientes
  # reciben VERSION_DEV y VERSION_PRO como variables de entorno.
  pair = next_pair(last)
  # Los nombres salen del pipeline: --dev-var=NOMBRE y --pro-var=NOMBRE. Un nombre
  # invalido se rechaza aca: el parser de $OUTPUT de kanban descarta en silencio las
  # lineas cuya clave no es un identificador, y el job siguiente vería la variable vacia.
  names = { dev: "VERSION_DEV", pro: "VERSION_PRO" }
  ARGV.each do |arg|
    flag, value = arg.split("=", 2)
    key = { "--dev-var" => :dev, "--pro-var" => :pro }[flag]
    next unless key
    abort "#{flag} necesita un nombre valido (letras, numeros y _, sin empezar por numero): #{value.inspect}" unless value =~ /\A[A-Za-z_][A-Za-z0-9_]*\z/
    names[key] = value
  end
  abort "--dev-var y --pro-var no pueden llamarse igual: #{names[:dev]}" if names[:dev] == names[:pro]
  puts "#{names[:dev]}=#{pair[:dev]}", "#{names[:pro]}=#{pair[:pro]}"
elsif ARGV.include?("--json")
  puts JSON.generate(last: last, next: nxt, channel: channel, lane: lane, group: group)
elsif ARGV.include?("--env")
  puts "NEXT_VERSION=#{nxt}", "NEXT_CHANNEL=#{channel}", "NEXT_LANE=#{lane}", "LAST_VERSION=#{last}"
else
  puts "last=#{last}", "next=#{nxt}", "channel=#{channel}", "lane=#{lane}", "group=#{group}"
end
