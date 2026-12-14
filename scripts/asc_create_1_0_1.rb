# Creates App Store version 1.0.1 for ai.zoix.app if it is missing. Nothing else.
# Uses the same spaceship client as fastlane deliver. Never prints key material.
require "spaceship"
token = Spaceship::ConnectAPI::Token.create(
  key_id: ENV.fetch("ASC_KEY_ID"), issuer_id: ENV.fetch("ASC_ISSUER_ID"),
  filepath: ENV.fetch("ASC_KEY_PATH"), duration: 1200, in_house: false
)
Spaceship::ConnectAPI.token = token
app = Spaceship::ConnectAPI::App.find("ai.zoix.app")
abort("No app with bundle id ai.zoix.app") if app.nil?
existing = app.get_app_store_versions(filter: { platform: "IOS" }).find { |v| v.version_string == "1.0.1" }
if existing
  puts "Version 1.0.1 already exists: #{existing.app_store_state}"
else
  begin
    resp = Spaceship::ConnectAPI.post_app_store_version(app_id: app.id, attributes: { platform: "IOS", versionString: "1.0.1", releaseType: "MANUAL" })
    v = resp.to_models.first
    puts "Created version 1.0.1: #{v.app_store_state}"
  rescue => e
    abort("Create 1.0.1 failed: #{e.class}: #{e.message}")
  end
end
