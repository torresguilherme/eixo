require 'rails_helper'

RSpec.describe PortalDateHelper do
  describe '#portal_article_date' do
    let(:time) { Time.zone.local(2026, 12, 22, 10) }

    it 'uses the long date of a locale that has one' do
      expect(I18n.with_locale(:pt_BR) { helper.portal_article_date(time) }).to eq('22 de dezembro de 2026')
    end

    it 'keeps the short English date for a locale without date formats' do
      expect(I18n.with_locale(:hr) { helper.portal_article_date(time) }).to eq('Dec 22, 2026')
    end
  end
end
