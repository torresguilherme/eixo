a = Account.find(1)
puts "RESULT feature_flags=#{a.feature_flags.inspect}"
puts "RESULT enabled_features=#{(a.respond_to?(:enabled_features) ? a.enabled_features : 'n/a').inspect}"
puts "RESULT installation=#{GlobalConfigService.load('INSTALLATION_NAME', nil).inspect}"
