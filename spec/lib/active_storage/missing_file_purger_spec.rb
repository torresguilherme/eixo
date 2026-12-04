require 'rails_helper'

RSpec.describe ActiveStorage::MissingFilePurger do
  let(:io) { StringIO.new }
  let(:company) { create(:company, :with_avatar, :without_domain) }
  let(:blob) { company.avatar.blob }

  def remove_file(active_storage_blob)
    active_storage_blob.service.delete(active_storage_blob.key)
  end

  describe '#perform' do
    it 'purges an attached blob whose file is missing' do
      remove_file(blob)

      result = described_class.new(io: io).perform

      expect(result[:purged]).to eq(1)
      expect(result[:failed]).to eq(0)
      expect(ActiveStorage::Blob.exists?(blob.id)).to be(false)
      expect(company.reload.avatar.attached?).to be(false)
    end

    it 'keeps blobs whose file is present' do
      result = described_class.new(io: io).perform

      expect(result[:purged]).to eq(0)
      expect(ActiveStorage::Blob.exists?(blob.id)).to be(true)
      expect(company.reload.avatar.attached?).to be(true)
    end

    it 'purges an unattached blob whose file is missing' do
      orphan = ActiveStorage::Blob.create_and_upload!(io: StringIO.new('data'), filename: 'orphan.txt', content_type: 'text/plain')
      remove_file(orphan)

      result = described_class.new(io: io).perform

      expect(result[:purged]).to eq(1)
      expect(ActiveStorage::Blob.exists?(orphan.id)).to be(false)
    end

    context 'with dry_run' do
      it 'reports the missing file without deleting anything' do
        remove_file(blob)

        result = described_class.new(io: io, dry_run: true).perform

        expect(result[:purged]).to eq(1)
        expect(ActiveStorage::Blob.exists?(blob.id)).to be(true)
        expect(company.reload.avatar.attached?).to be(true)
        expect(io.string).to include('[dry-run]')
      end
    end
  end
end
