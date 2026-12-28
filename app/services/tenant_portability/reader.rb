class TenantPortability::Reader
  Archive = TenantPortability::Archive
  Catalog = TenantPortability::Catalog

  attr_reader :manifest

  def initialize(zip)
    @zip = zip
  end

  def validate!
    names = @zip.entries.map(&:name)
    invalid! if names.size > Archive::MAX_FILES + 2 || names.uniq != names

    @manifest = read_manifest
    validate_files!(names)
    validate_records!
    manifest
  end

  def each_record
    @zip.get_input_stream(Archive::RECORDS) do |input|
      while (line = input.gets("\n", Archive::MAX_ROW_SIZE + 1))
        invalid! if line.bytesize > Archive::MAX_ROW_SIZE || !line.end_with?("\n")

        yield Archive.parse(line)
      end
    end
  end

  def with_document(id, &block)
    @zip.get_input_stream(Catalog.file_name(id), &block)
  end

  private

  def read_manifest
    result = Archive.parse(manifest_body)
    raise Archive::Invalid, 'The source format or application version is incompatible' unless compatible?(result)

    validate_account!(result['account'])
    validate_counts!(result['counts'])
    invalid! unless uuid?(result['package_id'])
    invalid! unless result['files'].is_a?(Hash) && result['files'].key?(Archive::RECORDS)
    result
  end

  def manifest_body
    entry = @zip.find_entry(Archive::MANIFEST)
    invalid! unless entry&.file? && entry.size.between?(1, Archive::MAX_MANIFEST_SIZE)

    body = entry.get_input_stream { |input| input.read(Archive::MAX_MANIFEST_SIZE + 1) }
    invalid! if body.bytesize > Archive::MAX_MANIFEST_SIZE
    body
  end

  def compatible?(result)
    result.is_a?(Hash) && result['format'] == Archive::VERSION && result['source_version'] == Archive.current_version
  end

  def uuid?(value)
    value.is_a?(String) && value.match?(/\A[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\z/)
  end

  def validate_account!(account)
    invalid! unless account.is_a?(Hash) && account.keys.sort == %w[locale name reporting_timezone]
    invalid! unless valid_name?(account['name']) && Account.locales.key?(account['locale'])
    invalid! unless valid_timezone?(account['reporting_timezone'])
  end

  def valid_name?(value)
    value.is_a?(String) && value.present? && value.length <= 255
  end

  def valid_timezone?(value)
    value.nil? || (value.is_a?(String) && ActiveSupport::TimeZone[value])
  end

  def validate_counts!(counts)
    invalid! unless counts.is_a?(Hash) && counts.keys.sort == Catalog::ENTITIES.keys.sort
    invalid! unless counts.values.all? { |count| count.is_a?(Integer) && count.between?(0, Archive::MAX_ROWS) }
    invalid! unless counts.values.sum <= Archive::MAX_ROWS
  end
  def validate_files!(names)
    files = manifest.fetch('files')
    invalid! unless names.sort == (files.keys + [Archive::MANIFEST]).sort

    total = 0
    File.open(File::NULL, 'wb') do |sink|
      files.each do |name, metadata|
        limit = name == Archive::RECORDS ? Archive::MAX_SIZE : Archive::MAX_FILE_SIZE
        validate_entry!(@zip.find_entry(name), name, metadata, limit)
        total += metadata.fetch('bytes')
        invalid! if total > Archive::MAX_SIZE

        actual = @zip.get_input_stream(name) { |input| Archive.copy(input, sink, limit: limit) }
        raise Archive::Invalid, 'Archive entry checksum or size mismatch' unless metadata == actual
      end
    end
  end

  def validate_entry!(entry, name, metadata, limit)
    invalid! unless entry&.file? && valid_path?(name)
    invalid! unless valid_metadata?(metadata, limit) && entry.size == metadata['bytes']
  end

  def valid_metadata?(metadata, limit)
    return false unless metadata.is_a?(Hash) && metadata.keys.sort == %w[bytes sha256]

    valid_size?(metadata['bytes'], limit) && metadata['sha256'].is_a?(String) && metadata['sha256'].match?(/\A[0-9a-f]{64}\z/)
  end

  def valid_path?(name)
    name == Archive::RECORDS || name.match?(%r{\Adocuments/[1-9][0-9]*\z})
  end

  def valid_size?(value, limit)
    value.is_a?(Integer) && value.between?(0, limit)
  end
  def validate_records!
    @seen = Catalog::ENTITIES.keys.index_with { Set.new }
    @documents = Set.new
    row_count = 0
    each_record do |row|
      row_count += 1
      invalid! if row_count > Archive::MAX_ROWS
      validate_record!(row)
    end
    invalid! unless @seen.transform_values(&:size) == manifest.fetch('counts')
    invalid! unless @documents == (manifest.fetch('files').keys - [Archive::RECORDS]).to_set
  end

  def validate_record!(row)
    validate_record_header!(row)
    name = row.fetch('entity')
    definition = Catalog::ENTITIES.fetch(name)
    id = row.fetch('id')
    attributes = row.fetch('attributes')
    invalid! unless attributes.is_a?(Hash) && attributes.keys.sort == definition.keys.sort
    invalid! if @seen.fetch(name).include?(id)

    attributes.each { |column, value| validate_attribute!(definition, column, value) }
    validate_document!(row) unless row['document'].nil?
    @seen.fetch(name).add(id)
  end

  def validate_record_header!(row)
    invalid! unless row.is_a?(Hash) && row.keys.sort == %w[attributes document entity id]
    invalid! unless Catalog::ENTITIES.key?(row['entity'])
    invalid! unless row['id'].is_a?(Integer) && row['id'].positive?
  end

  def validate_document!(row)
    document = row['document']
    invalid! unless row['entity'] == Catalog::DOCUMENT_ENTITY && document.is_a?(Hash) && document.keys == ['filename']
    invalid! unless valid_filename?(document['filename'])

    name = Catalog.file_name(row['id'])
    invalid! unless manifest.fetch('files').key?(name)
    @documents.add(name)
  end

  def valid_filename?(value)
    value.is_a?(String) && value.bytesize.between?(1, 255) && value == ActiveStorage::Filename.new(value).sanitized
  end
  def validate_attribute!(definition, key, value)
    model = definition.model
    column = model.columns_hash.fetch(key)
    return if value.nil? && column.null

    related = definition.links[key]
    valid = if related
              value.is_a?(Integer) && @seen.fetch(related).include?(value)
            else
              TenantPortability::Attribute.valid?(model, column, value)
            end
    invalid! unless valid
  end

  def invalid!
    raise Archive::Invalid, 'Invalid entry, field or relationship in the migration package'
  end
end
