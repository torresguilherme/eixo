class TenantPortability::Restore
  Archive = TenantPortability::Archive
  Catalog = TenantPortability::Catalog
  LOCAL_FEATURES = %w[crm_pipeline catalog proposals finance].freeze
  PACKAGE_KEY = 'portability_package_id'.freeze

  def initialize(path:)
    @path = path
  end

  def call(owner: nil, dry_run: true)
    raise Archive::Invalid, 'Invalid package size' unless File.file?(@path) && File.size(@path).between?(1, Archive::MAX_SIZE)

    Zip::File.open(@path) do |zip|
      @reader = TenantPortability::Reader.new(zip)
      @manifest = @reader.validate!
      return @manifest if dry_run

      restore(owner)
    end
  rescue Zip::Error => e
    raise Archive::Invalid, "Cannot read ZIP archive (#{e.class.name})"
  end

  private

  def restore(owner)
    raise Archive::Invalid, 'Restore is restricted to self-hosted installations' if official_installation?
    raise Archive::Invalid, 'Select a confirmed local owner' unless owner&.confirmed?
    raise Archive::Invalid, 'Select private storage before restoring documents' unless supported_storage?

    @staged_blobs = {}
    existing = restored_account(owner)
    return existing if existing

    stage_documents
    owner.with_lock { restored_account(owner) || create_account(owner) }
  ensure
    remove_unattached_blobs
  end

  def official_installation?
    %w[EIXO_HOSTED_DEMO_INSTANCE EIXO_MANAGED_HOSTING_INSTANCE].any? do |key|
      ActiveModel::Type::Boolean.new.cast(ENV.fetch(key, nil))
    end
  end

  def supported_storage?
    service = ActiveStorage::Blob.service
    DataExports::Storage.private?(service) && !service.is_a?(ActiveStorage::Service::MirrorService)
  end

  def restored_account(owner)
    owner.accounts.find_each.detect { |account| account.internal_attributes[PACKAGE_KEY] == @manifest.fetch('package_id') }
  end

  # Upload first, outside the account transaction. On exception, unattached
  # blobs can be purged independently of the account rollback.
  def stage_documents
    @reader.each_record do |row|
      next unless row['document']

      Tempfile.create('eixo-restore-') do |temporary|
        temporary.binmode
        id = row.fetch('id')
        actual = @reader.with_document(id) { |input| Archive.copy(input, temporary, limit: Archive::MAX_FILE_SIZE) }
        raise Archive::Invalid, 'Document checksum or size mismatch' unless actual == @manifest.fetch('files').fetch(Catalog.file_name(id))

        temporary.rewind
        blob = ActiveStorage::Blob.create_after_unfurling!(io: temporary, filename: row.fetch('document').fetch('filename'))
        @staged_blobs[id] = blob
        blob.upload_without_unfurling(temporary)
      end
    end
  end

  def create_account(owner)
    @ids = Catalog::ENTITIES.keys.index_with { {} }
    account = Account.create!(@manifest.fetch('account').merge(internal_attributes: { PACKAGE_KEY => @manifest.fetch('package_id') }))
    account.enable_features!(*LOCAL_FEATURES)
    @reader.each_record { |row| insert_record(account, row) }
    refresh_counts(account)
    account.account_users.create!(user: owner, role: :administrator)
    account
  end

  def insert_record(account, row)
    name = row.fetch('entity')
    definition = Catalog::ENTITIES.fetch(name)
    attributes = remap_attributes(account, definition, row.fetch('attributes'))
    attributes['public_token'] = SecureRandom.urlsafe_base64(16) if name == 'proposals'

    # Historical inputs have been validated by Reader. Running business callbacks would replay events.
    id = definition.model.insert!(attributes, returning: %w[id]).rows.first.first # rubocop:disable Rails/SkipsModelValidations
    original_id = row.fetch('id')
    @ids.fetch(name)[original_id] = id
    attach_document(id, @staged_blobs.fetch(original_id)) if row['document']
  end

  def remap_attributes(account, definition, original_attributes)
    attributes = original_attributes.merge('account_id' => account.id)
    definition.links.each do |column, related|
      original_id = attributes.fetch(column)
      attributes[column] = @ids.fetch(related).fetch(original_id) if original_id
    end
    attributes
  end

  def attach_document(id, blob)
    # The staged private blob and restored document are already verified. Do not enqueue callbacks inside the restore transaction.
    attributes = { record_type: 'ProposalDocument', record_id: id, name: 'file', blob_id: blob.id }
    ActiveStorage::Attachment.insert!(attributes) # rubocop:disable Rails/SkipsModelValidations
  end

  def refresh_counts(account)
    contacts = account.contacts.group(:company_id).count
    account.companies.find_each { |company| company.update!(contacts_count: contacts.fetch(company.id, 0)) }
    categories = account.catalog_products.group(:catalog_category_id).count
    account.catalog_categories.find_each { |category| category.update!(catalog_products_count: categories.fetch(category.id, 0)) }
    suppliers = account.catalog_products.group(:catalog_supplier_id).count
    account.catalog_suppliers.find_each { |supplier| supplier.update!(catalog_products_count: suppliers.fetch(supplier.id, 0)) }
  end

  def remove_unattached_blobs
    @staged_blobs&.each_value do |blob|
      blob.purge unless blob.attachments.exists?
    end
  end
end
