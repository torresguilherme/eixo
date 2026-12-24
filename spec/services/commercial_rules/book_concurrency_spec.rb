require 'rails_helper'

# Two real connections: a publication and a message that is about to go cannot cross each other.
RSpec.describe CommercialRules::Book do
  self.use_transactional_tests = false

  let!(:account) { create(:account) }

  after do
    [CommercialRuleRevision, CommercialRule, CommercialRuleBook].each { |model| model.where(account_id: account.id).delete_all }
    account.delete
  end

  it 'makes a publication wait for the message being sent, and the next message see it' do
    rule = CommercialRules::Desk.new(account, nil).save(nil, kind: 'fee', name: 'Taxa', terms: { amount: '9', per: 'order', required: true })
    CommercialRules::Desk.new(account, nil).confirm(rule)
    holding = Queue.new
    order = Queue.new

    sender = Thread.new do
      ActiveRecord::Base.connection_pool.with_connection do
        ActiveRecord::Base.transaction do
          described_class.hold(account) do
            holding << true
            sleep 0.3
            order << [:sent, described_class.new(account).version]
          end
        end
      end
    end
    holding.pop
    CommercialRules::Desk.new(account, nil).publish([rule])
    order << [:published, described_class.new(account).version]
    sender.join

    expect([order.pop, order.pop]).to eq([[:sent, 0], [:published, 1]])
  end

  it 'lets only one of two people confirm what both were seeing' do
    rule = CommercialRules::Desk.new(account, nil).save(nil, kind: 'fee', name: 'Taxa', terms: { amount: '9', per: 'order', required: true })
    seen = rule.current.lock_version
    results = Array.new(2) do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          CommercialRules::Desk.new(Account.find(account.id), nil).confirm(CommercialRule.find(rule.id), lock_version: seen)
          :ok
        rescue CommercialRules::Desk::Stale
          :stale
        end
      end
    end.map(&:value)

    expect(results).to contain_exactly(:ok, :stale)
  end
end
