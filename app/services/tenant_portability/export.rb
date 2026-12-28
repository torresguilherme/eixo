require 'tmpdir'

class TenantPortability::Export
  Archive = TenantPortability::Archive
  Catalog = TenantPortability::Catalog

  def initialize(account:, user:)
    @account = account
    @user = user
  end

  def call(path:)
    authorize!
    Dir.mktmpdir('eixo-portability-') do |directory|
      path_to_package = File.join(directory, 'portability.zip')
      build_package(path_to_package, directory)
      publish(path_to_package, path)
    end
    @manifest
  end

  private

  def authorize!
    return if @user.confirmed? && @account.account_users.administrator.exists?(user_id: @user.id)

    raise Pundit::NotAuthorizedError
  end

  def build_package(path, directory)
    @entries = {}
    @counts = {}
    @seen = Catalog::ENTITIES.keys.index_with { Set.new }
    @rows = 0
    @bytes = 0
    path_to_records = File.join(directory, 'records.jsonl')
    Zip::OutputStream.open(path) do |zip|
      File.open(path_to_records, 'wb', 0o600) { |records| write_records(records, zip) }
      File.open(path_to_records, 'rb') { |records| write_entry(zip, Archive::RECORDS, records, Archive::MAX_SIZE) }
      @manifest = manifest
      zip.put_next_entry(Archive::MANIFEST)
      zip.write(JSON.generate(@manifest))
    end
    raise Archive::Invalid, 'Package exceeds size limit' if File.size(path) > Archive::MAX_SIZE
  end

  def write_records(output, zip)
    Catalog::ENTITIES.each do |name, definition|
      relation = definition.model.where(account_id: @account.id)
      relation = relation.with_attached_file if name == Catalog::DOCUMENT_ENTITY
      relation.find_each { |record| write_record(output, zip, name, definition, record) }
      @counts[name] = @seen.fetch(name).size
    end
  end

  def write_record(output, zip, name, definition, record)
    attributes = definition.keys.index_with { |key| serialize(record.read_attribute(key)) }
    assert_relationships!(definition, attributes)
    document = document_metadata(zip, record) if name == Catalog::DOCUMENT_ENTITY && record.file.attached?
    row = JSON.generate('entity' => name, 'id' => record.id, 'attributes' => attributes, 'document' => document)
    raise Archive::Invalid, 'Record exceeds package limits' if row.bytesize >= Archive::MAX_ROW_SIZE || @rows >= Archive::MAX_ROWS

    output.write(row, "\n")
    @rows += 1
    @bytes += row.bytesize + 1
    check_size!
    @seen.fetch(name).add(record.id)
  end

  def assert_relationships!(definition, attributes)
    definition.links.each do |column, related|
      id = attributes.fetch(column)
      next if id.nil? || @seen.fetch(related).include?(id)

      raise Archive::Invalid, 'A relationship points outside the portable account data'
    end
  end

  def document_metadata(zip, record)
    blob = record.file.blob
    raise Archive::Invalid, 'Document exceeds package limits' if @entries.size >= Archive::MAX_FILES || blob.byte_size > Archive::MAX_FILE_SIZE

    blob.open do |input|
      write_entry(zip, Catalog.file_name(record.id), input, Archive::MAX_FILE_SIZE)
    end
    { 'filename' => blob.filename.sanitized }
  end

  def write_entry(zip, name, input, limit)
    zip.put_next_entry(name)
    @entries[name] = Archive.copy(input, zip, limit: limit)
    @bytes += @entries[name].fetch('bytes') unless name == Archive::RECORDS
    check_size!
  end

  def check_size!
    raise Archive::Invalid, 'Package exceeds size limit' if @bytes > Archive::MAX_SIZE
  end

  def manifest
    {
      'format' => Archive::VERSION,
      'package_id' => SecureRandom.uuid,
      'source_version' => Archive.current_version,
      'created_at' => Time.current.utc.iso8601(6),
      'account' => { 'name' => @account.name, 'locale' => @account.locale, 'reporting_timezone' => @account.reporting_timezone },
      'counts' => @counts,
      'files' => @entries,
      'reconfigure' => Catalog::RECONFIGURE
    }
  end

  def serialize(value)
    case value
    when BigDecimal then value.to_s('F')
    when Time, ActiveSupport::TimeWithZone then value.utc.iso8601(6)
    when Date then value.iso8601
    else value
    end
  end

  def publish(source, destination)
    File.open(destination, File::WRONLY | File::CREAT | File::EXCL, 0o600) do |file|
      file.binmode
      IO.copy_stream(source, file)
    end
  end
end
