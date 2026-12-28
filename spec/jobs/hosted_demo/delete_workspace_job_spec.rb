# frozen_string_literal: true

require 'rails_helper'

RSpec.describe HostedDemo::DeleteWorkspaceJob do
  let(:account) { create(:account, custom_attributes: { hosted_demo: true }) }
  let(:owner) { create(:user, :administrator, account: account) }
  let(:deadline) { Time.utc(2026, 12, 28, 10) }
  let(:demo) do
    HostedDemo.create!(account: account, user: owner, policy_version: 'test-policy', consented_at: deadline - 17.days,
                       starts_at: deadline - 17.days, expires_at: deadline - 7.days, retention_ends_at: deadline)
  end

  around do |example|
    with_modified_env EIXO_HOSTED_DEMO_INSTANCE: 'true' do
      example.run
    end
  end

  it 'keeps the account and exports until the retention window closes' do
    travel_to(deadline - 1.second) { described_class.perform_now(demo.id) }

    expect(account.reload).to be_persisted
    expect(demo.reload).to be_persisted
    expect(owner.reload).to be_persisted
  end

  it 'removes an expired workspace and its private export data, including on retries' do
    export = account.data_exports.create!(initiated_by: owner, name: 'Demo contacts', data_type: 'contacts',
                                          export_options: { column_names: ['name'] })
    notice = demo.notices.create!(kind: 'ended', due_at: deadline - 7.days)
    demo_id = demo.id

    travel_to(deadline) do
      described_class.perform_now(demo_id)
      described_class.perform_now(demo_id)
    end

    expect(HostedDemo.exists?(demo_id)).to be(false)
    expect(HostedDemoNotice.exists?(notice.id)).to be(false)
    expect(DataExport.exists?(export.id)).to be(false)
    expect(Account.exists?(account.id)).to be(false)
    expect(User.exists?(owner.id)).to be(false)
  end

  it 'keeps the owner and data associated with a separate account' do
    other_account = create(:account)
    create(:account_user, account: other_account, user: owner)
    contact = create(:contact, account: other_account)

    travel_to(deadline) { described_class.perform_now(demo.id) }

    expect(Account.exists?(account.id)).to be(false)
    expect(User.exists?(owner.id)).to be(true)
    expect(Contact.exists?(contact.id)).to be(true)
  end

  it 'purges the private export blob and bytes from the storage service' do
    export = account.data_exports.create!(initiated_by: owner, name: 'Demo contacts', data_type: 'contacts',
                                          export_options: { column_names: ['name'] })
    export.export_file.attach(io: StringIO.new("name\nSample\n"), filename: 'contacts.csv')
    blob = export.export_file.blob
    expect(blob.service.exist?(blob.key)).to be(true)

    travel_to(deadline) do
      perform_enqueued_jobs(only: ActiveStorage::PurgeJob) { described_class.perform_now(demo.id) }
    end

    expect(ActiveStorage::Blob.exists?(blob.id)).to be(false)
    expect(blob.service.exist?(blob.key)).to be(false)
  end
end
