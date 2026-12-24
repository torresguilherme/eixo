# The published conditions as information the agent can cite ([CC12]), said in the same words the
# company confirmed. Those about what the customer is asking come first.
class AiAgents::Commerce::ConditionSources
  LIMIT = 40

  def initialize(account, query: '')
    @account = account
    @stems = AiAgents::TextMatch.stems(query)
  end

  # In Portuguese, like the rest of the instructions.
  def perform
    I18n.with_locale(:pt_BR) { sources }
  end

  private

  def sources
    rules = CommercialRules::Book.new(@account).rules
    texts = rules.index_with { |rule| CommercialRules::Sentence.new(rule, products: products, categories: categories).to_s }
    texts.sort_by { |rule, text| [-(AiAgents::TextMatch.stems("#{rule.name} #{text}") & @stems).size, rule.id] }.first(LIMIT).map do |rule, text|
      AiAgents::PromptBuilder::Source.new(id: "CC#{rule.id}", kind: 'condition', title: rule.name, name: rule.name, text: "#{text}#{question(rule)}")
    end
  end

  def question(rule)
    label = rule.conditions.find { |condition| condition['field'] == 'question' }&.fetch('label')
    " (pergunta: #{label})" if label
  end

  def products
    @products ||= @account.catalog_products.pluck(:id, :name).to_h
  end

  def categories
    @categories ||= @account.catalog_categories.pluck(:id, :name).to_h
  end
end
