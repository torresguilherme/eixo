require 'zip'
require 'digest'

class TenantPortability::Archive
  class Invalid < StandardError; end

  VERSION = 1
  RECORDS = 'records.jsonl'.freeze
  MANIFEST = 'manifest.json'.freeze
  MAX_SIZE = 256.megabytes
  MAX_FILE_SIZE = 25.megabytes
  MAX_MANIFEST_SIZE = 1.megabyte
  MAX_ROW_SIZE = 512.kilobytes
  MAX_ROWS = 100_000
  MAX_FILES = 3_000
  CHUNK_SIZE = 64.kilobytes

  def self.current_version
    Chatwoot.config.fetch(:version)
  end

  def self.copy(input, output, limit:)
    sha = Digest::SHA256.new
    size = 0
    while (chunk = input.read(CHUNK_SIZE))
      size += chunk.bytesize
      raise Invalid, 'File exceeds package limits' if size > limit

      sha.update(chunk)
      output.write(chunk)
    end
    { 'bytes' => size, 'sha256' => sha.hexdigest }
  end

  def self.parse(value)
    JSON.parse(value)
  rescue JSON::ParserError
    raise Invalid, 'Invalid package JSON'
  end
end
