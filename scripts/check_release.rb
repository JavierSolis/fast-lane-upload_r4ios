#!/usr/bin/env ruby
# Uso: scripts/check_release.sh [dev:0.6.64] [pro:0.6.65]
#
# Verifica que una subida quedo cerrada:
#   1. El snippet de GitLab devuelve las versiones esperadas de dev y pro.
#   2. Los grupos Dev Interno y Qa-PRO tienen asignada esa misma version.
#
# Sin argumentos, lo esperado es lo que publica el snippet. Asi se detecta el caso
# que bloquea a los testers: el snippet exige una version que su grupo todavia no
# tiene asignada.
#
# Sale con codigo 1 si algo no cuadra.

require "json"
require "dotenv"
require "spaceship"

APP_ID = "6778547821"
SNIPPET_URL = "https://gitlab.com/api/v4/projects/dev-sat%2Fr4-config/snippets/6070011/files/main/versiones/raw"
CHANNELS = {
  "dev" => "Dev Interno",
  "pro" => "Qa-PRO"
}

Dotenv.load(File.expand_path("../fastlane/.env", __dir__))

def semver_key(version)
  version.to_s.split(".").map(&:to_i)
end

def mark(ok)
  ok ? "OK" : "FALLA"
end

expected = ARGV.each_with_object({}) do |arg, acc|
  key, value = arg.split(":", 2)
  abort "Argumento invalido: #{arg}. Uso: scripts/check_release.sh [dev:0.6.64] [pro:0.6.65]" unless CHANNELS.key?(key) && value
  acc[key] = value
end

# La URL raw publica pasa por una CDN que retiene la version anterior varios
# minutos; la API de GitLab no, por eso se consulta por aca. Va con curl y no con
# Net::HTTP porque el OpenSSL de Ruby falla validando el certificado de GitLab.
begin
  snippet = JSON.parse(`curl -sf "#{SNIPPET_URL}"`)
rescue StandardError => e
  abort "No se pudo leer el snippet: #{e.message}"
end

CHANNELS.each_key { |key| expected[key] ||= snippet[key] }

apple_id = ENV["APPLE_ID"]
abort "Falta APPLE_ID en fastlane/.env" if apple_id.to_s.empty?

begin
  Spaceship::ConnectAPI.login(apple_id)
rescue StandardError => e
  abort "La sesion de App Store Connect no sirve (vencida o revocada). Renovarla con:\n\n" \
        "    #{File.expand_path(__dir__)}/check_release.sh --auth\n\n" \
        "Detalle: #{e.message.lines.first}"
end

groups = Spaceship::ConnectAPI.get_beta_groups(filter: { app: APP_ID }, limit: 200).to_models

failures = 0

CHANNELS.each do |key, group_name|
  want = expected[key]
  have_snippet = snippet[key]
  snippet_ok = have_snippet == want
  failures += 1 unless snippet_ok

  group = groups.find { |g| g.name == group_name }
  latest = nil
  if group
    build_ids = Spaceship::ConnectAPI.get_builds_for_beta_group(group_id: group.id).to_models.map(&:id)
    unless build_ids.empty?
      builds = Spaceship::ConnectAPI.get_builds(
        filter: { id: build_ids.join(",") },
        includes: "preReleaseVersion",
        limit: 200
      ).to_models
      latest = builds.max_by { |b| semver_key(b.app_version) }
    end
  end

  group_ok = latest && latest.app_version == want && latest.processing_state == "VALID"
  failures += 1 unless group_ok

  puts "#{key.upcase} (esperado #{want})"
  puts "  Snippet      #{have_snippet || '-'}  #{mark(snippet_ok)}"
  if group.nil?
    puts "  #{group_name.ljust(12)} grupo no encontrado  FALLA"
  elsif latest.nil?
    puts "  #{group_name.ljust(12)} sin builds asignados  FALLA"
  else
    puts "  #{group_name.ljust(12)} #{latest.app_version} (build #{latest.version}, #{latest.processing_state})  #{mark(group_ok)}"
  end
end

puts
if failures.zero?
  puts "Todo cuadra."
else
  puts "#{failures} verificacion(es) fallaron."
  exit 1
end
