require 'rails_helper'

RSpec.describe Crm::NicheCatalog do
  describe '.keys' do
    it 'exposes the curated CRM niches' do
      expect(described_class.keys).to include('real_estate', 'healthcare', 'technology', 'other')
    end

    it 'has a unique key for every niche' do
      expect(described_class.keys).to eq(described_class.keys.uniq)
    end
  end

  describe '.find' do
    it 'returns the niche by key' do
      expect(described_class.find('healthcare')['key']).to eq('healthcare')
    end

    it 'returns nil for blank or unknown keys' do
      expect(described_class.find(nil)).to be_nil
      expect(described_class.find('')).to be_nil
      expect(described_class.find('nope')).to be_nil
    end
  end

  describe '.valid_key?' do
    it 'checks the key against the catalog' do
      expect(described_class.valid_key?('other')).to be true
      expect(described_class.valid_key?('nope')).to be false
    end
  end

  describe '.serialize' do
    it 'localizes the label and returns the recommended features' do
      payload = described_class.serialize(described_class.find('real_estate'), 'pt_BR')

      expect(payload[:label]).to eq('Imobiliária')
      expect(payload[:recommended_features]).to include('labels')
    end

    it 'falls back to english for an unknown locale' do
      payload = described_class.serialize(described_class.find('real_estate'), 'xx')

      expect(payload[:label]).to eq('Real estate')
    end

    it 'treats pt-BR as pt_BR' do
      payload = described_class.serialize(described_class.find('real_estate'), 'pt-BR')

      expect(payload[:label]).to eq('Imobiliária')
    end
  end

  describe 'catalog integrity' do
    it 'gives every niche a unique pipeline name for each locale' do
      %w[en pt_BR].each do |locale|
        names = described_class.keys.map do |key|
          described_class.localized(described_class.find(key).dig('pipeline', 'name'), locale)
        end

        expect(names).to eq(names.uniq), "duplicated pipeline name for #{locale}: #{names.inspect}"
      end
    end

    it 'only recommends features that exist in features.yml' do
      known = Featurable::FEATURE_LIST.pluck('name')

      described_class.all.each do |niche|
        features = niche['recommended_features'] || []
        expect(features - known).to be_empty, "unknown feature for #{niche['key']}: #{(features - known).inspect}"
      end
    end

    it 'gives every niche a distinct feature set so the sidebar adapts per niche' do
      sets = described_class.keys.map { |key| (described_class.find(key)['recommended_features'] || []).sort }

      expect(sets).to eq(sets.uniq), "nichos com o mesmo conjunto de funções: #{sets.inspect}"
    end
  end
end
