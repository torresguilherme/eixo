require 'rails_helper'

RSpec.describe CrmPipeline::Deals::AutomationActionService do
  let(:account) { create(:account) }
  let(:agent) { create(:user, account: account) }
  let(:pipeline) { create(:pipeline, account: account) }
  let(:stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
  let(:deal) { create(:deal, account: account, pipeline: pipeline, pipeline_stage: stage) }
  let(:rule) { build(:automation_rule, account: account, event_name: 'deal_stage_changed', actions: actions) }

  def action(action_name, params)
    { 'action_name' => action_name, 'action_params' => params }
  end

  describe '#perform' do
    context 'with move_deal_stage' do
      let(:next_stage) { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'open') }
      let(:actions) { [action('move_deal_stage', [next_stage.id])] }

      it 'moves the deal to the requested stage' do
        described_class.new(rule: rule, account: account, deal: deal).perform

        expect(deal.reload.pipeline_stage).to eq(next_stage)
      end

      it 'does not dispatch a new stage-changed event for its own change' do
        allow(Rails.configuration.dispatcher).to receive(:dispatch)

        described_class.new(rule: rule, account: account, deal: deal).perform

        expect(Rails.configuration.dispatcher).not_to have_received(:dispatch).with('deal.stage_changed', anything, anything)
      end
    end

    context 'with close_deal' do
      let(:actions) { [action('close_deal', ['won'])] }

      before { create(:pipeline_stage, account: account, pipeline: pipeline, stage_type: 'won') }

      it 'closes the deal as won' do
        described_class.new(rule: rule, account: account, deal: deal).perform

        expect(deal.reload.status).to eq('won')
      end
    end

    context 'with create_task' do
      let(:actions) { [action('create_task', [{ 'title' => 'Follow up', 'due_in_minutes' => 60 }])] }

      it 'creates a task on the deal' do
        described_class.new(rule: rule, account: account, deal: deal).perform

        task = deal.tasks.last
        expect(task).to be_present
        expect(task.title).to eq('Follow up')
        expect(task.assignee).to eq(deal.assignee)
      end

      it 'sets the due date from the delay in minutes' do
        described_class.new(rule: rule, account: account, deal: deal).perform

        expect(deal.tasks.last.due_at).to be_within(1.minute).of(1.hour.from_now)
      end

      context 'when the action carries the title as a plain string' do
        let(:actions) { [action('create_task', ['Call the customer'])] }

        it 'uses the string as the task title' do
          described_class.new(rule: rule, account: account, deal: deal).perform

          expect(deal.tasks.last.title).to eq('Call the customer')
        end
      end
    end

    context 'with assign_deal' do
      let(:actions) { [action('assign_deal', [agent.id])] }

      it 'assigns the deal to the given agent' do
        described_class.new(rule: rule, account: account, deal: deal).perform

        expect(deal.reload.assignee).to eq(agent)
      end

      it 'clears the assignee when nil is given' do
        deal.update!(assignee: agent)
        actions[0][:action_params] = ['nil']

        described_class.new(rule: rule, account: account, deal: deal).perform

        expect(deal.reload.assignee).to be_nil
      end

      context 'with round_robin' do
        let(:conversation) { create(:conversation, account: account) }
        let(:online_agents) { create_list(:user, 2, account: account, role: :agent) }

        before do
          create(:deal_conversation, deal: deal, conversation: conversation)
          online_agents.each do |member|
            create(:inbox_member, inbox: conversation.inbox, user: member)
            member.account_users.find_by(account: account).update!(availability: 'online', accepts_conversations: true)
          end
          allow(OnlineStatusTracker).to receive(:get_available_users).and_return(
            online_agents.to_h { |member| [member.id.to_s, 'online'] }
          )
          actions[0][:action_params] = ['round_robin']
        end

        it 'assigns a member of the linked conversation inbox' do
          described_class.new(rule: rule, account: account, deal: deal).perform

          expect(online_agents).to include(deal.reload.assignee)
        end

        it 'leaves the deal untouched when it has no linked conversation' do
          deal.deal_conversations.destroy_all
          deal.update!(assignee: agent)

          described_class.new(rule: rule, account: account, deal: deal).perform

          expect(deal.reload.assignee).to eq(agent)
        end
      end
    end

    context 'with send_message on the linked conversation' do
      let(:conversation) { create(:conversation, account: account) }
      let(:actions) { [action('send_message', ['Hello from automation'])] }

      before { create(:deal_conversation, deal: deal, conversation: conversation) }

      it 'sends a message on the linked conversation' do
        expect do
          described_class.new(rule: rule, account: account, deal: deal).perform
        end.to change { conversation.messages.count }.by(1)

        expect(conversation.messages.last.content).to eq('Hello from automation')
      end
    end

    context 'when the deal has no linked conversation' do
      let(:actions) { [action('send_message', ['Hello'])] }

      it 'does not raise' do
        expect do
          described_class.new(rule: rule, account: account, deal: deal).perform
        end.not_to raise_error
      end
    end

    context 'with send_webhook_event' do
      let(:actions) { [action('send_webhook_event', ['https://example.com/hook'])] }

      it 'enqueues a webhook carrying the deal' do
        expect do
          described_class.new(rule: rule, account: account, deal: deal).perform
        end.to have_enqueued_job(WebhookJob).with('https://example.com/hook', hash_including(:deal))
      end

      it 'includes the linked conversation data when the deal has one' do
        conversation = create(:conversation, account: account)
        create(:deal_conversation, deal: deal, conversation: conversation)

        expect do
          described_class.new(rule: rule, account: account, deal: deal).perform
        end.to have_enqueued_job(WebhookJob).with(
          'https://example.com/hook',
          hash_including(:deal, :id, :account)
        )
      end
    end

    context 'when an action fails' do
      let(:actions) { [action('close_deal', ['cancelled'])] }

      it 'captures the error and keeps processing other actions' do
        expect(ChatwootExceptionTracker).to receive(:new).and_call_original

        expect do
          described_class.new(rule: rule, account: account, deal: deal).perform
        end.not_to raise_error
      end
    end
  end
end
