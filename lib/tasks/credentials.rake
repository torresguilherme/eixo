# See docs/CRIPTOGRAFIA_CREDENCIAIS.md. None of these tasks prints a credential.
namespace :credentials do
  desc 'Count the stored credentials that are encrypted, in plain text or unreadable with the current keys'
  task status: :environment do
    report = Credentials::Migrator.new.status
    report.each { |column, line| puts format('%-45s %s', column, line.map { |key, value| "#{key}=#{value}" }.join('  ')) if line.values.any?(&:positive?) }
    abort 'Some credentials cannot be read with the current keys.' if report.values.any? { |line| line[:unreadable].positive? }
    abort 'Some credentials are in plain text.' if ENV['EXIGIR'] == 'sim' && report.values.any? { |line| line[:plain].positive? }
  end

  desc 'Encrypt the stored credentials'
  task encrypt: :environment do
    puts "#{Credentials::Migrator.new.seal} records encrypted"
    GlobalConfig.clear_cache
  end

  desc 'Bring the credentials back to what the previous version can read, before a rollback'
  task decrypt: :environment do
    puts "#{Credentials::Migrator.new.unseal} records decrypted"
    GlobalConfig.clear_cache
  end

  desc 'Encrypt everything again with the current primary key'
  task rotate: :environment do
    puts "#{Credentials::Migrator.new.rotate} records encrypted again"
    GlobalConfig.clear_cache
  end
end
