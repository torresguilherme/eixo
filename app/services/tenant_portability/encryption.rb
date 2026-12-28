require 'English'
require 'tempfile'
require 'tmpdir'

# GnuPG is an operator dependency. The application never receives private keys
# or passphrases and the subprocess gets an explicit argument vector.
class TenantPortability::Encryption
  Archive = TenantPortability::Archive
  MAX_ENCRYPTED_SIZE = Archive::MAX_SIZE + 1.megabyte

  def self.encrypt(path:, destination:, recipient:)
    unless recipient.match?(/\A(?:[0-9a-fA-F]{40}|[0-9a-fA-F]{64})\z/)
      raise Archive::Invalid, 'Set the verified fingerprint of the receiving owner'
    end

    Dir.mktmpdir('eixo-gpg-') do |directory|
      staged = File.join(directory, 'transfer.gpg')
      transform(path, staged, MAX_ENCRYPTED_SIZE, '--compress-algo', 'none', '--recipient', recipient, '--encrypt')
      File.open(destination, File::WRONLY | File::CREAT | File::EXCL, 0o600) do |output|
        output.binmode
        IO.copy_stream(staged, output)
      end
    end
  end

  def self.decrypt(path:, destination:)
    unless File.file?(path) && File.size(path).between?(1, MAX_ENCRYPTED_SIZE)
      raise Archive::Invalid, 'Invalid encrypted transfer size'
    end

    Tempfile.create('eixo-gpg-status-') do |status|
      transform(path, destination, Archive::MAX_SIZE, '--status-fd', '3', '--decrypt', status: status)
      status.rewind
      raise Archive::Invalid, 'Transfer must be encrypted' unless status.each_line.any? { |line| line.start_with?("[GNUPG:] DECRYPTION_OKAY") }
    end
  end

  def self.transform(path, destination, limit, *operation, status: File::NULL)
    command = ['gpg', '--no-options', '--batch', '--auto-key-locate', 'local', '--no-auto-key-retrieve', '--output', '-', *operation, '--',
               File.expand_path(path)]
    bytes = IO.popen(command, 'rb', err: File::NULL, 3 => status) do |input|
      File.open(destination, File::WRONLY | File::CREAT | File::EXCL, 0o600) do |output|
        output.binmode
        IO.copy_stream(input, output, limit + 1)
      end
    end
    raise Archive::Invalid, 'GnuPG could not validate or process this transfer' unless $CHILD_STATUS.success? && bytes.between?(1, limit)
  rescue Errno::ENOENT
    raise Archive::Invalid, 'GnuPG is unavailable in the operator environment'
  end
  private_class_method :transform
end
