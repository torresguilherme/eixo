require 'rails_helper'

# Money is marked as received only by a person (Finance, Pix reconciliation) or by the
# payment provider's signed webhook. The AI agent, the Salesbot and automation rules act on
# their own, so none of their code may write a finance entry or a Pix charge. (Replies that
# claim a payment arrived are blocked by AiAgents::Guard, covered in its own spec.)
RSpec.describe 'Automated actors and payments' do # rubocop:disable RSpec/DescribeClass
  let(:automated_code) do
    %w[
      app/services/ai_agents
      app/services/automation_flows
      app/services/automation_rules
      app/jobs/automation_flows
    ]
  end
  let(:money_records) { /\b(FinanceTransaction|PixCharge|finance_transactions|pix_charges)\b/ }

  it 'keeps finance entries and Pix charges out of the AI agent, the Salesbot and automations' do
    root = Rails.root.to_s
    offenders = automated_code.flat_map { |dir| Dir[Rails.root.join(dir, '**/*.rb')] }
                              .select { |file| File.read(file).match?(money_records) }
                              .map { |file| file.delete_prefix("#{root}/") }

    expect(offenders).to be_empty
  end
end
