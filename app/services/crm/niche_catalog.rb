# Catálogo de nichos de CRM (ver config/niches.yml).
#
# Responsabilidade única: ler e localizar os presets. Não toca no banco. O
# `Crm::NicheSetupService` (enterprise) é quem aplica o preset à conta.
class Crm::NicheCatalog
  # Fallback quando o locale da conta não tem tradução no catálogo.
  DEFAULT_LOCALE = 'en'.freeze
  # pt e pt_BR compartilham os mesmos textos no catálogo.
  LOCALE_ALIASES = { 'pt' => 'pt_BR' }.freeze

  class << self
    def all
      data
    end

    def keys
      data.pluck('key')
    end

    def find(key)
      return nil if key.blank?

      data.find { |niche| niche['key'] == key.to_s }
    end

    def valid_key?(key)
      keys.include?(key.to_s)
    end

    # Payload para a API: só o que a interface precisa para listar/selecionar.
    # Os textos saem já localizados pelo locale da conta.
    def serialize(niche, locale)
      return nil if niche.blank?

      {
        key: niche['key'],
        icon: niche['icon'],
        label: localized(niche['label'], locale),
        description: localized(niche['description'], locale),
        highlight: localized(niche['highlight'], locale),
        recommended_features: niche['recommended_features'] || []
      }
    end

    def serialize_all(locale)
      data.map { |niche| serialize(niche, locale) }
    end

    # Aceita um texto simples ou um hash { 'en' => ..., 'pt_BR' => ... }.
    def localized(value, locale)
      return value if value.is_a?(String)
      return '' if value.blank?

      resolved = resolve_locale(locale)
      value[resolved] || value[DEFAULT_LOCALE] || value.values.first
    end

    private

    def resolve_locale(locale)
      code = locale.to_s
      return DEFAULT_LOCALE if code.blank?

      alias_code = LOCALE_ALIASES[code]
      return alias_code if alias_code && data_locales.include?(alias_code)

      # pt-BR / pt_BR / pt-br -> pt_BR
      normalized = code.tr('-', '_')
      return normalized if data_locales.include?(normalized)

      primary = normalized.split('_').first
      return LOCALE_ALIASES[primary] if LOCALE_ALIASES[primary]

      DEFAULT_LOCALE
    end

    def data_locales
      @data_locales ||= data.flat_map { |niche| niche['label']&.keys || [] }.uniq.freeze
    end

    def data
      @data ||= YAML.safe_load(Rails.root.join('config/niches.yml').read, aliases: false).freeze
    end
  end
end
