require 'rails_helper'

RSpec.describe SuperAdmin::FeaturesHelper do
  it 'escapes plan values while preserving the formatting from translations' do
    allow(ChatwootHub).to receive(:pricing_plan).and_return('premium')
    allow(ChatwootHub).to receive(:pricing_plan_quantity).and_return('5 < 10')

    I18n.with_locale(:en) do
      expect(described_class.plan_details).to include('<span class="font-semibold">5 &lt; 10 agents</span>')
    end
  end
end
