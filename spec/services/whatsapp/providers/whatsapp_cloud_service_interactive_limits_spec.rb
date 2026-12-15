require 'rails_helper'

# WhatsApp refuses the whole interactive message when a button or list row title is over
# its limit, so the provider cuts the text to fit instead of failing the send.
describe Whatsapp::Providers::WhatsappCloudService do
  subject(:service) { described_class.new(whatsapp_channel: whatsapp_channel) }

  let(:whatsapp_channel) do
    create(:channel_whatsapp, provider: 'whatsapp_cloud', validate_provider_config: false, sync_templates: false)
  end

  it 'cuts reply button titles to 20 characters and keeps the id' do
    buttons = service.send(:create_buttons, [{ 'title' => 'Acima de R$ 5.000 por mês', 'value' => 'alto' }])

    expect(buttons.first['reply']['title'].length).to be <= 20
    expect(buttons.first['reply']['id']).to eq('alto')
  end

  it 'cuts list row titles to 24 and descriptions to 72 characters' do
    rows = service.send(:create_rows, [{ 'title' => 'Plano empresarial completo anual', 'value' => 'anual',
                                         'description' => 'x' * 100 }])

    expect(rows.first['title'].length).to be <= 24
    expect(rows.first['description'].length).to be <= 72
  end
end
