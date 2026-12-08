require 'rails_helper'

# The network call is exercised by the application; here we cover the response handling the
# service owns: parsing, normalisation and graceful degradation, plus the guarantee that it never
# writes to the deal.
RSpec.describe CrmPipeline::Deals::FieldSuggestionService do
  let(:account) { create(:account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage, value: 1000) }

  def service
    described_class.new(deal: deal)
  end

  describe '#parse (via send)' do
    it 'normalises every recognised field' do
      raw = {
        value: '45000.50',
        expected_close_date: '2026-12-20',
        probability: '60',
        source: '  Referral  '
      }.to_json

      result = service.send(:parse, raw)

      expect(result[:value]).to eq(BigDecimal('45000.50'))
      expect(result[:expected_close_date]).to eq(Date.new(2026, 12, 20))
      expect(result[:probability]).to eq(60)
      expect(result[:source]).to eq('Referral')
    end

    it 'omits fields that are absent or unusable' do
      raw = { value: 'not a number', probability: 200 }.to_json

      result = service.send(:parse, raw)

      expect(result).not_to have_key(:value)
      expect(result).not_to have_key(:probability)
    end

    it 'keeps a zero probability, which is a valid suggestion' do
      expect(service.send(:parse, { probability: 0 }.to_json)[:probability]).to eq(0)
    end

    it 'ignores fields that are not suggestable' do
      raw = { custom_attributes: { 'budget' => 'yes' }, name: 'Ignored' }.to_json

      result = service.send(:parse, raw)

      expect(result).to eq({})
    end

    it 'returns an empty hash for a non-JSON response' do
      expect(service.send(:parse, 'not json')).to eq({})
    end

    it 'returns an empty hash for a blank response' do
      expect(service.send(:parse, nil)).to eq({})
    end

    it 'strips markdown code fences around the JSON' do
      body = { source: 'Referral' }.to_json
      fenced = "```json\n#{body}\n```"

      expect(service.send(:parse, fenced)[:source]).to eq('Referral')
    end
  end

  describe '#perform' do
    it 'returns an empty hash and does not write when no LLM key is configured' do
      account.enable_features!('crm_pipeline', 'captain_integration')

      expect(service.perform).to eq({})
      expect(deal.reload.value).to eq(1000)
      expect(deal.reload.source).to be_nil
    end
  end

  describe '#context (via send)' do
    let(:channel) { create(:channel_widget, account: account) }
    let(:inbox) { channel.inbox }
    let(:conversation) { create(:conversation, account: account, inbox: inbox) }

    before do
      deal.update!(contact: conversation.contact)
      create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming,
                       content: 'Our budget is around 45 thousand and we need it by December.')
      create(:deal_conversation, deal: deal, conversation: conversation, account: account)
    end

    it 'includes the linked conversation messages so the model can read the facts' do
      context = service.send(:context)

      expect(context).to include('Recent conversation:')
      expect(context).to include('Customer: Our budget is around 45 thousand')
    end
  end
end
