File.write('/tmp/river_key', InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_API_KEY')&.value.to_s)
File.write('/tmp/river_endpoint', InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_ENDPOINT')&.value.to_s)
puts "key_present=#{InstallationConfig.find_by(name: 'CAPTAIN_OPEN_AI_API_KEY')&.value.present?}"
