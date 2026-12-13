// Starting texts for a new agent, so the company edits instead of writing
// from a blank page.
export const buildBusinessDescription = (t, account) => {
  const lines = [t('AI_AGENT.DEFAULTS.ABOUT', { name: account?.name || '' })];
  const website = account?.custom_attributes?.website;
  if (website) lines.push(t('AI_AGENT.DEFAULTS.WEBSITE', { website }));
  lines.push(t('AI_AGENT.DEFAULTS.ADDRESS'));
  lines.push(t('AI_AGENT.DEFAULTS.PAYMENT'));
  lines.push(t('AI_AGENT.DEFAULTS.DELIVERY'));
  return lines.join('\n');
};

export const newAgent = (t, account, inboxId) => ({
  id: null,
  inboxId: inboxId ? Number(inboxId) : null,
  enabled: false,
  name: t('AI_AGENT.DEFAULTS.NAME'),
  schedule: 'always',
  businessDescription: buildBusinessDescription(t, account),
  instructions: '',
  handoffMessage: '',
  useCatalog: true,
});

// The inboxes an agent makes most sense on come first: WhatsApp, then the
// other messaging channels. E-mail is left out (the agent writes chat-style).
const CHANNEL_ORDER = {
  'Channel::Whatsapp': 0,
  'Channel::Api': 1,
  'Channel::Telegram': 2,
  'Channel::FacebookPage': 2,
  'Channel::Instagram': 2,
  'Channel::WebWidget': 3,
};

export const agentInboxes = inboxes =>
  (inboxes || [])
    .filter(inbox => inbox.channel_type !== 'Channel::Email')
    .sort(
      (a, b) =>
        (CHANNEL_ORDER[a.channel_type] ?? 4) -
          (CHANNEL_ORDER[b.channel_type] ?? 4) || a.id - b.id
    );
