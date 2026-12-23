require 'rails_helper'

RSpec.describe AvatarField do
  def picture_for(resource)
    described_class.new(:avatar_url, nil, :show, resource: resource).avatar_url
  end

  it 'falls back to a picture that ships with the app' do
    [User.new, AgentBot.new].each do |resource|
      expect(Rails.public_path.join(picture_for(resource).delete_prefix('/'))).to exist
    end
  end
end
