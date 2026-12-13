import {
  newAgent,
  agentInboxes,
  buildBusinessDescription,
} from '../aiAgentDefaults';

const t = (key, params = {}) =>
  `${key}${Object.values(params).length ? `:${Object.values(params).join(',')}` : ''}`;

describe('aiAgentDefaults', () => {
  it('starts the description from the company name and website', () => {
    const text = buildBusinessDescription(t, {
      name: 'Padaria',
      custom_attributes: { website: 'padaria.com.br' },
    });

    expect(text).toContain('AI_AGENT.DEFAULTS.ABOUT:Padaria');
    expect(text).toContain('AI_AGENT.DEFAULTS.WEBSITE:padaria.com.br');
  });

  it('builds a new, switched off agent for the inbox', () => {
    expect(newAgent(t, { name: 'X' }, '7')).toMatchObject({
      id: null,
      inboxId: 7,
      enabled: false,
      schedule: 'always',
      useCatalog: true,
    });
  });

  it('lists WhatsApp inboxes first and leaves e-mail out', () => {
    const inboxes = [
      { id: 1, channel_type: 'Channel::WebWidget' },
      { id: 2, channel_type: 'Channel::Email' },
      { id: 3, channel_type: 'Channel::Whatsapp' },
    ];

    expect(agentInboxes(inboxes).map(inbox => inbox.id)).toEqual([3, 1]);
  });
});
