namespace :storage do
  desc 'Purge Active Storage blobs whose file is missing from the storage service'
  # Example: DRY_RUN=true bundle exec rake storage:purge_missing_files
  task purge_missing_files: :environment do
    dry_run = ActiveModel::Type::Boolean.new.cast(ENV.fetch('DRY_RUN', false))
    ActiveStorage::MissingFilePurger.new(dry_run: dry_run).perform
  end
end
