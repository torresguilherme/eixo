module CommercialRulesHelper
  # nil while the condition still lacks something to be said whole.
  def sentence_of(revision, products, categories)
    return if revision.nil? || revision.kind.nil?
    return unless !revision.suggested? || CommercialRules::Terms.new(Current.account, revision.kind, revision.terms).valid?

    CommercialRules::Sentence.new(CommercialRules::Book.rule(revision), products: products, categories: categories).to_s
  end
end
