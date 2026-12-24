# The contact's consent and its history. Anyone who can edit the contact can record a decision.
class Api::V1::Accounts::Contacts::CommunicationPreferencesController < Api::V1::Accounts::Contacts::BaseController
  HISTORY_LIMIT = 20

  def show
    authorize @contact, :show?
    render_preference
  end

  def update
    authorize @contact, :update?
    data = params.require(:preference).permit(:decision, :source, :note)
    Contacts::ConsentRecorder.new(
      @contact, decision: data[:decision], source: data[:source], note: data[:note].presence,
                recorded_by: (Current.user if Current.user.is_a?(User))
    ).perform
    render_preference
  end

  private

  def render_preference
    preference = ContactCommunicationPreference.for(@contact)
    events = ContactConsentEvent.where(contact_id: @contact.id).includes(:recorded_by).order(id: :desc).limit(HISTORY_LIMIT)
    render json: {
      marketing_status: preference.marketing_status, marketing_changed_at: preference.marketing_changed_at,
      do_not_contact: preference.do_not_contact,
      history: events.map do |event|
        event.as_json(only: %w[id decision purpose source note created_at]).merge(recorded_by: event.recorded_by&.name)
      end
    }
  end
end
