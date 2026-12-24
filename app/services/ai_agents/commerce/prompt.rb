# What AiAgents::PromptBuilder says about money when the agent has a price list: the conditions
# the company confirmed, how to ask for a calculation, and none of the math by hand.
module AiAgents::Commerce::Prompt
  # Which publication of the conditions this prompt was written with; nil when it does no math.
  def conditions_version
    sources
    @conditions_version
  end

  private

  def calculates?
    return @calculates if defined?(@calculates)

    @calculates = @agent.use_catalog? && @account.catalog_products.exists?(active: true)
  end

  # The number is read before the conditions: one published in between makes the answer stale.
  def condition_sources
    return [] unless calculates?

    @conditions_version = CommercialRules::Book.new(@account).version
    AiAgents::Commerce::ConditionSources.new(@account, query: @query).perform
  end

  def reviewed
    @reviewed ||= AiAgents::Commerce::ReviewedText.new(@account)
  end

  def accuracy
    text = AiAgents::Rules::COMMERCIAL_ACCURACY
    calculates? ? text.sub(AiAgents::Rules::BY_HAND, AiAgents::Rules::CALCULATED) : text
  end

  def quotes_format
    calculates? ? AiAgents::Commerce::Contract::FORMAT : '- quotes: sempre [].'
  end
end
