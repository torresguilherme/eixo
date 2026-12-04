import Settings from '../Settings.vue';

const computeWhatsappUnauthorized = context =>
  Settings.computed.whatsappUnauthorized.call(context);

const computeTabs = context => Settings.computed.tabs.call(context);

const tabContext = overrides => ({
  $t: key => key,
  accountId: 1,
  isAWebWidgetInbox: false,
  isATwilioWhatsAppChannel: false,
  isBandwidthInbox: false,
  isALineChannel: false,
  isAPIInbox: false,
  isAnEmailChannel: false,
  isEvolutionWhatsAppChannel: false,
  isATwilioChannel: false,
  isAWhatsAppCloudChannel: false,
  shouldShowWhatsAppConfiguration: false,
  shouldShowTwilioHealth: false,
  isFeatureEnabledonAccount: () => false,
  inbox: {},
  ...overrides,
});

describe('Inbox Settings', () => {
  it('shows WhatsApp reauthorization for embedded signup inboxes without checking account feature flags', () => {
    const isFeatureEnabledonAccount = vi.fn(() => false);

    const result = computeWhatsappUnauthorized({
      accountId: 1,
      isAWhatsAppCloudChannel: true,
      isEmbeddedSignupWhatsApp: true,
      isFeatureEnabledonAccount,
      isOnChatwootCloud: true,
      inbox: {
        reauthorization_required: true,
      },
    });

    expect(result).toBe(true);
    expect(isFeatureEnabledonAccount).not.toHaveBeenCalled();
  });

  it('does not show WhatsApp reauthorization for manual WhatsApp inboxes', () => {
    const result = computeWhatsappUnauthorized({
      isAWhatsAppCloudChannel: true,
      isEmbeddedSignupWhatsApp: false,
      inbox: {
        reauthorization_required: true,
      },
    });

    expect(result).toBe(false);
  });

  it('exposes the configuration tab for Evolution WhatsApp inboxes', () => {
    const tabs = computeTabs(
      tabContext({ isEvolutionWhatsAppChannel: true, isAWebWidgetInbox: false })
    );

    expect(tabs.map(tab => tab.key)).toContain('configuration');
  });

  it('hides the configuration tab for inboxes that have nothing to configure', () => {
    const tabs = computeTabs(tabContext({}));

    expect(tabs.map(tab => tab.key)).not.toContain('configuration');
  });
});
