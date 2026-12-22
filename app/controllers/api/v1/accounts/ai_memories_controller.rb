class Api::V1::Accounts::AiMemoriesController < Api::V1::Accounts::BaseController
  before_action :fetch_context
  rescue_from AiAgents::ContactMemoryEditor::InvalidOperation, with: :invalid_operation

  def show
    render_memory
  end

  def update
    return head :unauthorized unless administrator?

    editor = AiAgents::ContactMemoryEditor.new(@contact, actor: Current.user)
    if params.key?(:disabled)
      editor.update_disabled(params[:disabled])
    else
      editor.apply(params.require(:key), action: params.require(:operation), value: params[:value])
    end
    render_memory
  end

  private

  def fetch_context
    if params[:conversation_id]
      @conversation = Current.account.conversations.find_by!(display_id: params[:conversation_id])
      authorize @conversation, :show?
      @contact = @conversation.contact
    elsif administrator?
      @contact = Current.account.contacts.find(params[:contact_id])
    else
      head :unauthorized
    end
  end

  def render_memory
    memory = AiContactMemory.for(@contact)
    facts = memory.facts
    unless administrator?
      facts = facts.select { |_key, fact| fact['conversation_id'] == @conversation.id }
      facts = facts.transform_values { |entry| entry.except('previous', 'actor_id') }
    end
    render json: { payload: { facts: facts, disabled: memory.disabled?, manageable: administrator?,
                              profile: profile(memory) } }
  end

  def profile(memory)
    return {} if memory.disabled?

    { name: @contact.name, email: @contact.email }.reject do |key, _value|
      memory.facts.dig(key.to_s, 'status').in?(%w[erased invalid removed])
    end
  end

  def administrator?
    Current.account_user&.administrator?
  end

  def invalid_operation
    render_could_not_create_error(I18n.t('ai_agents.memory.invalid_operation'))
  end
end
