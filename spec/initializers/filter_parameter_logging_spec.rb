require 'rails_helper'

describe 'SQL logging of API and Pix credentials' do
  %w[token internal_attributes public_token webhook_token].each do |column|
    it "redacts #{column} in DEBUG binds" do
      filtered = ActiveRecord::Base.inspection_filter.filter_param(column, 'fictional-credential')

      expect(filtered.to_s).to eq('[FILTERED]')
    end
  end
end
