module SuperAdmin::GettingStartedHelper
  # The first-steps checklist is checked against real installation state, so it
  # reflects what is actually configured instead of a static list.
  def getting_started_steps
    [
      { key: :account, done: Account.exists?, url: super_admin_accounts_path },
      { key: :branding, done: GlobalConfig.get_value('BRAND_NAME').present?, url: getting_started_config_path('custom_branding') },
      { key: :smtp, done: GlobalConfig.get_value('SMTP_ADDRESS').present?, url: getting_started_config_path('smtp') },
      { key: :channel, done: Inbox.exists?, url: '/' },
      { key: :team, done: AccountUser.agent.exists?, url: super_admin_users_path }
    ]
  end

  def getting_started_progress
    steps = getting_started_steps
    { done: steps.count { |step| step[:done] }, total: steps.size }
  end

  def getting_started_stats
    [
      { label: t('super_admin.getting_started.stats.accounts'), value: Account.count },
      { label: t('super_admin.getting_started.stats.users'), value: User.count },
      { label: t('super_admin.getting_started.stats.inboxes'), value: Inbox.count },
      { label: t('super_admin.getting_started.stats.agents'), value: AccountUser.agent.count }
    ]
  end

  # Premium features carry `enterprise: true` in features.yml. `enabled` is
  # evaluated from the installation edition, so this reflects the real state
  # without the operator opening each screen.
  def getting_started_premium_features
    getting_started_features.filter_map do |key, attrs|
      next unless attrs['enterprise']

      {
        key: key,
        name: attrs['name'],
        description: attrs['description'],
        enabled: attrs['enabled'],
        url: getting_started_config_path(attrs['config_key'])
      }
    end
  end

  def getting_started_edition
    ChatwootApp.enterprise? ? 'enterprise' : 'community'
  end

  private

  # features.yml is read once per render and shared by the config links and the
  # premium availability list.
  def getting_started_features
    @getting_started_features ||= SuperAdmin::FeaturesHelper.available_features
  end

  # Links straight to the config screen when the installation exposes it, and
  # falls back to the Settings overview otherwise.
  def getting_started_config_path(config_key)
    enabled = getting_started_features.any? do |_feature, attrs|
      attrs['config_key'] == config_key && attrs['enabled']
    end
    enabled ? super_admin_app_config_path(config: config_key) : super_admin_settings_path
  end
end
