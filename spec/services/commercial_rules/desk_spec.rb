require 'rails_helper'

RSpec.describe CommercialRules::Desk do
  let(:account) { create(:account) }
  let(:user) { create(:user, :administrator, account: account) }
  let(:desk) { described_class.new(account, user) }
  let(:fee) { { amount: '90.00', per: 'order', required: true } }
  let(:book) { CommercialRules::Book.new(account) }

  def write(name = 'Limpeza', **terms)
    desk.save(nil, kind: 'fee', name: name, terms: fee.merge(terms))
  end

  it 'only puts in use what was confirmed and published, one step at a time' do
    rule = write
    expect(book.rules).to be_empty
    expect { desk.publish([rule]) }.to raise_error(described_class::Stale)

    desk.confirm(rule)
    expect(CommercialRules::Book.new(account).rules).to be_empty

    desk.publish([rule])
    expect(CommercialRules::Book.new(account)).to have_attributes(version: 1, rules: [have_attributes(name: 'Limpeza')])
    expect(rule.reload.published).to have_attributes(created_by: user, confirmed_by: user, published_by: user)
  end

  it 'keeps the condition in force while its change is written, and what it said after it' do
    rule = write
    desk.confirm(rule)
    desk.publish([rule])
    desk.save(rule, kind: 'fee', name: 'Limpeza', terms: fee.merge(amount: '120.00'))
    expect(book.rules.first.terms['amount']).to eq('90.00')

    desk.confirm(rule)
    desk.publish([rule])
    expect(rule.reload.revisions.order(:number).map { |item| [item.status, item.terms['amount']] })
      .to eq([['archived', '90.00'], ['published', '120.00']])
    expect(CommercialRules::Book.new(account).version).to eq(2)
  end

  it 'asks for a new confirmation after an edit' do
    rule = write
    desk.confirm(rule)
    desk.save(rule, kind: 'fee', name: 'Limpeza', terms: fee.merge(amount: '95.00'))

    expect(rule.reload.current).to have_attributes(status: 'draft', confirmed_by: nil)
  end

  it 'refuses to act on what the person was not seeing' do
    rule = write
    seen = rule.current.lock_version
    desk.save(rule, kind: 'fee', name: 'Limpeza', terms: fee.merge(amount: '95.00'))

    expect { desk.confirm(rule, lock_version: seen) }.to raise_error(described_class::Stale)
    expect { desk.save(rule, kind: 'fee', name: 'X', terms: fee, lock_version: seen) }.to raise_error(described_class::Stale)
  end

  it 'publishes all or none, and not what contradicts something in force' do
    [write, write('Limpeza', amount: '50.00'), write('Exame')].each { |rule| desk.confirm(rule) }

    expect { desk.publish(account.commercial_rules.to_a) }.to raise_error(described_class::Invalid) { |error|
      expect(error.errors).to eq([{ field: 'base', code: 'conflict', names: %w[Limpeza Limpeza] }])
    }
    expect(CommercialRules::Book.new(account)).to have_attributes(rules: [], version: 0)
  end

  it 'turns off at once and keeps the history' do
    rule = write
    desk.confirm(rule)
    desk.publish([rule])
    desk.disable(rule)

    expect(CommercialRules::Book.new(account)).to have_attributes(rules: [], version: 2)
    expect(rule.reload.current).to have_attributes(status: 'disabled', closed_by: user)
  end

  it 'never rewrites what a customer may have been told' do
    rule = write
    desk.confirm(rule)
    desk.publish([rule])

    expect(rule.reload.published.update(terms: {})).to be(false)
  end
end
