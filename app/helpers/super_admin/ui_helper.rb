# Tailwind classes for form controls. Rails builds those tags (`f.text_field`, `select_tag`, `check_box_tag` and so on),
# so the classes are passed to them; everything else is a partial. Tailwind scans this file: every class must be a literal here.
module SuperAdmin::UiHelper
  INPUT = %w[
    block min-h-9 w-full rounded-lg border border-n-slate-6 bg-n-solid-1 px-3 py-1.5 text-body-main text-n-slate-12 outline-none
    transition-colors placeholder:text-n-slate-10 hover:border-n-slate-8 focus:border-n-brand focus:ring-2 focus:ring-n-brand/25
    disabled:cursor-not-allowed disabled:bg-n-slate-3 disabled:text-n-slate-10 touch:min-h-11 touch:text-base
  ].join(' ').freeze

  CLASSES = {
    input: INPUT,
    select: "#{INPUT} appearance-none bg-chevron pe-9",
    checkbox: 'size-4 shrink-0 cursor-pointer accent-n-brand disabled:cursor-not-allowed touch:size-5'
  }.freeze

  def ui(name, extra = nil)
    class_names(CLASSES.fetch(name), extra)
  end

  # Installation config titles and descriptions live in config/installation_config.yml
  # as English source strings; the console overlays a translation when one exists
  # and otherwise falls back to the YAML value.
  def config_title(key, config)
    t("super_admin.app_configs.#{key}.title", default: config['display_title'] || key.titleize)
  end

  def config_description(key, config)
    return if config['description'].blank?

    t("super_admin.app_configs.#{key}.description", default: config['description'])
  end

  def config_options(key, config)
    config['options'].map do |value, label|
      [t("super_admin.app_configs.#{key}.options.#{value}", default: label), value]
    end
  end

  # The Monitor page builds its metric names with stable English keys; the map
  # lets the label follow the console language while the key stays consistent.
  METRIC_LABELS = {
    'EIXO version' => 'version',
    'EIXO edition' => 'edition',
    'Git SHA' => 'git_sha',
    'Postgres alive' => 'postgres_alive',
    'Redis alive' => 'redis_alive',
    'Database Migrations' => 'database_migrations',
    'Redis version' => 'redis_version',
    'Redis number of connected clients' => 'redis_connected_clients',
    "Redis 'maxclients' setting" => 'redis_maxclients',
    'Redis memory used' => 'redis_memory_used',
    'Redis memory peak' => 'redis_memory_peak',
    'Redis total memory available' => 'redis_memory_total',
    "Redis 'maxmemory' setting" => 'redis_maxmemory',
    "Redis 'maxmemory_policy' setting" => 'redis_maxmemory_policy'
  }.freeze

  def metric_label(key)
    slug = METRIC_LABELS[key]
    return key if slug.blank?

    t("super_admin.instance_status.metrics.#{slug}", default: key)
  end

  # The Monitor page stores status values as stable English tokens; these are the
  # ones the page renders as a badge and should follow the console language too.
  METRIC_VALUE_KEYS = %w[true false completed pending].freeze

  def metric_value(value)
    key = value.to_s
    return t("super_admin.instance_status.values.#{key}", default: key.titleize) if METRIC_VALUE_KEYS.include?(key)

    key.titleize
  end

  # Select fields (account status, user type, account role, banner type) render
  # the stored English token as a badge. The console shows a translated label
  # while the badge tone still comes from the stable token.
  FIELD_VALUE_TONES = {
    'active' => :success,
    'suspended' => :danger,
    'administrator' => :info,
    'super_admin' => :accent,
    'error' => :danger,
    'warning' => :warning,
    'info' => :info,
    'feature_announcement' => :accent
  }.freeze

  def field_value_label(field)
    return field.data if field.data.blank? || field.attribute == :locale

    key = field.data.to_s.underscore
    t("super_admin.field_values.#{field.attribute}.#{key}", default: field.data.to_s.titleize)
  end

  def field_value_tone(field)
    FIELD_VALUE_TONES[field.data.to_s.underscore]
  end

  # The account limits field renders a fixed set of limit keys; these live here so
  # the show and form pages follow the console language.
  def account_limit_label(key)
    t("super_admin.account_limits.#{key}", default: key.to_s.humanize)
  end
end
