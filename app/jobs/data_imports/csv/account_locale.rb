# The messages kept with the import are read by the company, so they follow its language.
module DataImports::Csv::AccountLocale
  extend ActiveSupport::Concern

  included do
    around_perform do |job, block|
      I18n.with_locale(job.arguments.first.account.locale || I18n.default_locale, &block)
    end
  end
end
