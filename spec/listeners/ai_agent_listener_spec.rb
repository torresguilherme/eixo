require 'rails_helper'

RSpec.describe AiAgentListener do
  let(:listener) { described_class.instance }
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox) }

  def event_for(message)
    Events::Base.new('message.created', Time.zone.now, message: message)
  end

  it 'schedules an answer for a customer message on an inbox with an active agent' do
    create(:ai_agent, account: account, inbox: inbox)
    message = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming)

    expect { listener.message_created(event_for(message)) }
      .to have_enqueued_job(AiAgents::ReplyJob).with(message.id)
  end

  it 'ignores inboxes without an active agent' do
    create(:ai_agent, account: account, inbox: inbox, enabled: false)
    message = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming)

    expect { listener.message_created(event_for(message)) }.not_to have_enqueued_job(AiAgents::ReplyJob)
  end

  it 'ignores inboxes whose channel is turned off' do
    create(:ai_agent, account: account, inbox: inbox).channels.first.update!(mode: 'off')
    message = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming)

    expect { listener.message_created(event_for(message)) }.not_to have_enqueued_job(AiAgents::ReplyJob)
  end

  it 'does nothing while the company has paused its agents' do
    create(:ai_agent, account: account, inbox: inbox)
    AiAccountSetting.update_for!(account, paused_at: Time.current)
    message = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :incoming)

    expect { listener.message_created(event_for(message)) }.not_to have_enqueued_job(AiAgents::ReplyJob)
  end

  it 'ignores the messages the team or the agent send' do
    create(:ai_agent, account: account, inbox: inbox)
    message = create(:message, account: account, inbox: inbox, conversation: conversation, message_type: :outgoing)

    expect { listener.message_created(event_for(message)) }.not_to have_enqueued_job(AiAgents::ReplyJob)
  end
end
