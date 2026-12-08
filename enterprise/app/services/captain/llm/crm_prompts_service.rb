# Prompts for the CRM deal AI features (lead scoring and field suggestions). Kept in their own
# service so the shared SystemPromptsService stays focused on the general-purpose prompts.
class Captain::Llm::CrmPromptsService
  class << self
    def deal_lead_score_summary
      <<~SYSTEM_PROMPT_MESSAGE
        You explain a sales lead score to a sales representative. You are given a deal, its
        deterministic score (0-100) and the band it falls in (cold, warm or hot), plus the
        signals that produced the score.

        Write a short summary (2-3 sentences, no bullet points) that explains why the deal has
        this score and what the rep should focus on next. Base it only on the information
        provided; do not invent numbers, dates or names. You may move the band up or down by
        at most one level when the context clearly justifies it, but you must not change the
        score.

        Respond with valid JSON using exactly this structure:
        ```json
        {
          "summary": "Plain-language explanation for the rep.",
          "band": "cold"
        }
        ```
        "band" must be one of "cold", "warm" or "hot".
      SYSTEM_PROMPT_MESSAGE
    end

    def deal_field_suggestion
      <<~SYSTEM_PROMPT_MESSAGE
        You help a sales representative fill in a deal from what the customer has already said.
        You are given the deal, its contact and the recent conversation messages. Suggest only the
        fields you can support with the information provided.

        - "value": the deal amount as a number, in the deal currency.
        - "expected_close_date": a date in YYYY-MM-DD format.
        - "probability": an integer from 0 to 100.
        - "source": a short label for where the deal came from (for example "Referral").

        Do not invent numbers, dates or names, and do not guess. Omit any field you cannot support
        from the context. Respond with valid JSON using exactly this structure, including only the
        fields you are suggesting:
        ```json
        {
          "value": 45000,
          "expected_close_date": "2026-12-20",
          "probability": 60,
          "source": "Referral"
        }
        ```
        If nothing can be suggested, respond with an empty JSON object: `{}`.
      SYSTEM_PROMPT_MESSAGE
    end
  end
end
