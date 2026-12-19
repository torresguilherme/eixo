require 'rails_helper'

RSpec.describe AiAgents::VersionDiff do
  it 'shows an explicit false when the draft disables catalog use' do
    published = { 'use_catalog' => true }
    draft = { 'use_catalog' => false }

    expect(described_class.new(published, draft).changes).to eq([{ field: 'use_catalog', before: true, after: false }])
  end
end
