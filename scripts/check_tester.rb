#!/usr/bin/env ruby
# Uso: bundle exec ruby scripts/check_tester.rb <email>
# Busca un tester de TestFlight por correo, lista sus grupos y el build
# mas alto (por version semantica) que cada grupo tiene asignado.

require "spaceship"

email = ARGV[0]

if email.to_s.empty?
  abort "Uso: bundle exec ruby scripts/check_tester.rb <email>"
end

Spaceship::ConnectAPI.login(ENV["APPLE_ID"])

def semver_key(version)
  version.to_s.split(".").map(&:to_i)
end

testers = Spaceship::ConnectAPI.get_beta_testers(
  filter: { email: email },
  includes: "betaGroups,apps"
).to_models

if testers.empty?
  puts "No se encontro ningun tester con el correo #{email}."
  exit 1
end

testers.each do |tester|
  puts "Tester: #{tester.email} (inviteType: #{tester.invite_type})"
  groups = tester.beta_groups || []

  if groups.empty?
    puts "  Sin grupos asignados en esta app."
    next
  end

  groups.each do |group|
    puts "  Grupo: #{group.name} (internal=#{group.is_internal_group})"

    build_ids = Spaceship::ConnectAPI
      .get_builds_for_beta_group(group_id: group.id)
      .to_models
      .map(&:id)

    if build_ids.empty?
      puts "    Sin builds asignados todavia."
      next
    end

    builds = Spaceship::ConnectAPI.get_builds(
      filter: { id: build_ids.join(",") },
      includes: "preReleaseVersion",
      limit: 200
    ).to_models

    ultimo = builds.max_by { |b| semver_key(b.app_version) }
    puts "    Ultimo build accesible: v#{ultimo.app_version} (build #{ultimo.version}) - #{ultimo.processing_state}"
  end
end
