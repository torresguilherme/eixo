require 'rails_helper'

describe CustomExceptions::Deal::InvalidOperation do
  reasons = %i[already_open already_closed move_closed_deal reopen_requires_open_stage pipeline_has_no_open_stage]

  %i[en pt_BR].each do |locale|
    it "has a message for every reason in #{locale}" do
      I18n.with_locale(locale) do
        reasons.each do |reason|
          expect(I18n.exists?("errors.crm_pipeline.deal.#{reason}", locale)).to be(true), "missing #{locale} #{reason}"
          expect(described_class.new(reason: reason).message).not_to include('Translation missing')
        end
      end
    end
  end
end
