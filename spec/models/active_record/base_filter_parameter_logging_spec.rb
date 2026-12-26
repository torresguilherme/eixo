require 'rails_helper'

RSpec.describe ActiveRecord::Base do
  %w[token internal_attributes public_token webhook_token].each do |column|
    it "redacts #{column} in DEBUG binds" do
      filtered = described_class.inspection_filter.filter_param(column, 'fictional-credential')

      expect(filtered.to_s).to eq('[FILTERED]')
    end
  end
end
