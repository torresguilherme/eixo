require 'rails_helper'
require 'tmpdir'

RSpec.describe TenantPortability::Restore do
  let(:source) { create(:account, name: 'Casa Ipê fictícia', locale: :pt_BR) }
  let(:administrator) { create(:user, account: source, role: :administrator) }
  let(:owner) { create(:user) }
  let(:contact) { create(:contact, account: source, name: 'Cecília da Silva') }
  let(:deal) { create(:deal, account: source, contact: contact, value: '250.51') }
  let(:proposal) do
    source.proposals.create!(
      title: 'Projeto fictício', contact: contact, deal: deal, currency: 'BRL',
      proposal_items_attributes: [{ name: 'Instalação', quantity: '1.500', unit_price: '180.33' }]
    )
  end
  let(:document) { create(:proposal_document, account: source, proposal: proposal, contact: contact, deal: deal) }
  let(:ledger) { create(:finance_account, account: source, currency: 'BRL') }

  let(:directory) { Dir.mktmpdir('portability-spec-') }
  let(:path) { File.join(directory, 'account.zip') }

  after { FileUtils.remove_entry_secure(directory) }

  def export
    TenantPortability::Export.new(account: source, user: administrator).call(path: path)
  end

  def attach_document
    document.file.attach(io: StringIO.new('Documento fictício'), filename: 'orçamento.txt')
  end

  it 'restores the isolated commercial graph, documents and exact decimals without replaying external delivery' do
    create(:contact, name: 'Outside account')
    attach_document
    payment = create(:finance_transaction, account: source, finance_account: ledger, deal: deal, contact: contact,
                                           amount: '250.51', status: 'paid')
    create(:finance_transaction, account: source, finance_account: ledger, deal: deal, contact: contact,
                                 amount: '25.37', kind: 'expense', status: 'paid', reversal_of: payment)
    export

    archive = described_class.new(path: path)
    expect { archive.call }.not_to change(Account, :count)
    account = archive.call(owner: owner, dry_run: false)
    expect(account).to have_attributes(
      users: contain_exactly(owner),
      account_users: contain_exactly(have_attributes(role: 'administrator')),
      inboxes: be_empty, hooks: be_empty
    )
    restored_proposal = account.proposals.sole
    restored_payment = account.finance_transactions.income.sole
    refund = account.finance_transactions.expense.sole
    file = account.proposal_documents.sole.file
    expect(restored_proposal).to have_attributes(
      contact: have_attributes(name: contact.name), contact_id: be > contact.id,
      total: proposal.reload.total, public_token: be_present
    )
    expect(restored_proposal.proposal_items.sole.quantity).to eq(BigDecimal('1.500'))
    expect(restored_payment.amount).to eq(BigDecimal('250.51'))
    expect(refund).to have_attributes(amount: BigDecimal('25.37'), reversal_of: restored_payment)
    expect([file.download, file.filename.to_s]).to eq([document.file.download, document.file.filename.to_s])
  end

  it 'remaps the pipeline and credentials into a new account and makes retries safe' do
    proposal
    exported = export
    expect(exported.fetch('counts')).to include('contacts' => 1, 'proposals' => 1)

    archive = described_class.new(path: path)
    account = archive.call(owner: owner, dry_run: false)
    expect(archive.call(owner: owner, dry_run: false)).to eq(account)
    expect(account.users).to contain_exactly(owner)
    expect(account.account_users.sole.role).to eq('administrator')
    expect([account.inboxes.count, account.hooks.count]).to eq([0, 0])
    restored_proposal = account.proposals.sole
    expect(restored_proposal.public_token).not_to eq(proposal.public_token)
    expect(restored_proposal.deal.pipeline_stage.pipeline).to eq(restored_proposal.deal.pipeline)
  end

  it 'rejects a non-admin and another account admin before creating an archive' do
    agent = create(:user, account: source, role: :agent)
    outsider = create(:user, account: create(:account), role: :administrator)
    [agent, outsider].each do |user|
      service = TenantPortability::Export.new(account: source, user: user)
      expect { service.call(path: path) }.to raise_error(Pundit::NotAuthorizedError)
    end
    expect(File.exist?(path)).to be(false)
  end

  it 'rejects changed document bytes before writing into the destination' do
    attach_document
    export
    Zip::File.open(path) do |zip|
      zip.get_output_stream("documents/#{document.id}") { |stream| stream.write('Documento fictíciA') }
    end

    expect do
      expect { described_class.new(path: path).call(owner: owner, dry_run: false) }
        .to raise_error(TenantPortability::Archive::Invalid, /checksum/)
    end.not_to change(Account, :count)
  end

  %w[EIXO_HOSTED_DEMO_INSTANCE EIXO_MANAGED_HOSTING_INSTANCE].each do |flag|
    it "refuses to apply to an official installation when #{flag} is enabled" do
      export
      with_modified_env(flag => 'true') do
        expect { described_class.new(path: path).call(owner: owner, dry_run: false) }
          .to raise_error(TenantPortability::Archive::Invalid, /self-hosted installations/)
      end
    end
  end

  it 'rejects unexpected archive paths without extracting them' do
    export
    Zip::File.open(path) do |zip|
      zip.get_output_stream('../unexpected') { |stream| stream.write('untrusted') }
    end

    expect { described_class.new(path: path).call }.to raise_error(TenantPortability::Archive::Invalid)
  end
end
