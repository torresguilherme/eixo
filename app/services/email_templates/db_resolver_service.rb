# frozen_string_literal: true

class EmailTemplates::DbResolverService < ActionView::Resolver
  def self.using(model, _options = {})
    new(model)
  end

  def initialize(model)
    super()
    @model = model
  end

  # Database overrides are resolved for the current account on each lookup.
  # rubocop:disable Metrics/ParameterLists
  def find_all(name, prefix = nil, partial = false, details = {}, key = nil, locals = [])
    _find_all(name, prefix, partial, details, key, locals.map(&:to_s).sort.freeze)
  end
  # rubocop:enable Metrics/ParameterLists

  def find_templates(name, prefix, partial, details = {}, *)
    details = {} unless details.is_a?(Hash)
    formats = Array(details[:formats])
    return [] if formats.present? && formats.exclude?(:html)

    layout = prefix.to_s.include?('layout')
    path = [prefix.presence, name].compact.join('/')
    locale = Array(details[:locale]).first.presence || EmailTemplate::DEFAULT_LOCALE
    lookup_names = layout ? [name] : [path, name].uniq
    template = matching_template(layout, lookup_names, locale)
    return [] unless template

    handler = ActionView::Template.registered_template_handler(:liquid)
    [ActionView::Template.new(template.body, "DB Template - #{template.id}", handler,
                              locals: [], format: :html, virtual_path: virtual_path(path, partial))]
  end

  private

  def template_scopes(layout)
    account = Current.account
    inbox = Current.inbox
    scopes = []
    if account && (!layout || account.feature_enabled?(:branded_email_templates))
      scopes << @model.where(account: account, inbox: inbox) if layout && inbox&.email?
      scopes << @model.where(account: account, inbox: nil)
    end
    scopes << @model.where(account: nil, inbox: nil)
  end

  def matching_template(layout, names, requested_locale)
    type = layout ? 'layout' : 'content'
    locales = EmailTemplate.locale_candidates(requested_locale)
    template_scopes(layout).each do |scope|
      locales.each do |locale|
        names.each do |name|
          template = scope.find_by(name: name, template_type: type, locale: locale)
          return template if template
        end
      end
    end
    nil
  end

  def virtual_path(path, partial)
    return path unless partial

    prefix, separator, name = path.rpartition('/')
    "#{prefix}#{separator}_#{name}"
  end
end
