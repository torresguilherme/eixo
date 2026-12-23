module PortalDateHelper
  # Article dates in the portal's language when the app ships a date format for
  # it (e.g. "22 de dezembro de 2026"); other locales keep the English short date.
  def portal_article_date(time)
    return time.strftime('%b %-d, %Y') unless I18n.exists?('date.formats.long')

    I18n.l(time.to_date, format: :long)
  end
end
