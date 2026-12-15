# Sends a Salesbot survey step: the inbox's CSAT survey, from inside a flow. Reuses the same
# template a resolved conversation gets, so the survey body and display type come from the
# inbox config. The step is explicit — the author placed it — so there is no "already sent"
# gate, unlike the resolved-conversation path.
class AutomationFlows::SurveySender
  pattr_initialize [:run!]

  def perform
    return false if conversation.blank?

    MessageTemplates::Template::CsatSurvey.new(conversation: conversation).perform
    true
  end

  private

  def conversation
    run.conversation
  end
end
