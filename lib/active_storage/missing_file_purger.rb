# frozen_string_literal: true

# Removes blobs whose file is gone from the storage service. The metadata row can
# outlive the file when storage is wiped or moved between deploys, and a dangling
# image blob then raises while Active Storage tries to process a variant, which
# surfaces as a 500 on any page that renders it.
#
# A blob that still has attachments is purged through them, because purging the
# blob first would trip the foreign-key guard and leave the attachment pointing
# at nothing.
class ActiveStorage::MissingFilePurger
  def initialize(dry_run: false, io: $stdout)
    @dry_run = dry_run
    @io = io
  end

  def perform
    counts = { scanned: 0, purged: 0, failed: 0 }

    ActiveStorage::Blob.find_each do |blob|
      counts[:scanned] += 1
      next if blob.service.exist?(blob.key)

      purge(blob, counts)
    end

    report(counts)
    counts
  end

  private

  def purge(blob, counts)
    if @dry_run
      counts[:purged] += 1
      @io.puts "[dry-run] would purge blob #{blob.id} (#{blob.filename})"
      return
    end

    if blob.attachments.exists?
      blob.attachments.each(&:purge)
    else
      blob.purge
    end

    counts[:purged] += 1
    @io.puts "Purged blob #{blob.id} (#{blob.filename})"
  rescue StandardError => e
    counts[:failed] += 1
    @io.puts "Failed to purge blob #{blob.id}: #{e.class}: #{e.message}"
  end

  def report(counts)
    action = @dry_run ? 'found' : 'purged'
    @io.puts "Scanned #{counts[:scanned]} blobs: #{counts[:purged]} missing files #{action}, #{counts[:failed]} failed."
  end
end
