# Gibt den Prüf- und Veröffentlichungsstatus der App-Versionen aus (App Store Connect API).
require "spaceship"

token = Spaceship::ConnectAPI::Token.create(
  key_id: ENV.fetch("ASC_KEY_ID"),
  issuer_id: ENV.fetch("ASC_ISSUER_ID"),
  filepath: ENV.fetch("ASC_KEY_PATH")
)
Spaceship::ConnectAPI.token = token

app = Spaceship::ConnectAPI::App.find("de.podolskis.kleineentdecker")
puts "App: #{app.name}"
app.get_app_store_versions.first(3).each do |version|
  puts "Version #{version.version_string}: #{version.app_store_state} (erstellt #{version.created_date})"
end
