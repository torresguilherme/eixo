import {
  newAgent,
  agentInboxes,
  buildBusinessDescription,
  applyTemplate,
  countBrackets,
  DEFAULT_RULES,
  RULES,
  TEMPLATES,
  EMOJI_MODES,
  withEmojiMode,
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
  it('starts new agents with the default rules and a friendly tone', () => {
    expect(newAgent(t, null, 1).settings).toMatchObject({
      tone: 'friendly',
      replyLength: 'short',
      emojiMode: 'moderate',
      rules: DEFAULT_RULES,
      faq: [],
    });
  });

  it('turns the old emoji switch into a mode', () => {
    expect(withEmojiMode({ useEmojis: false })).toEqual({ emojiMode: 'never' });
    expect(withEmojiMode({ useEmojis: true })).toEqual({
      emojiMode: 'moderate',
    });
    expect(withEmojiMode({ emojiMode: 'natural', useEmojis: false })).toEqual({
      emojiMode: 'natural',
    });
    TEMPLATES.forEach(template => {
      expect(EMOJI_MODES).toContain(template.emojiMode);
    });
  });

  it('only uses known rules in the templates', () => {
    TEMPLATES.forEach(template => {
      expect(template.rules.every(rule => RULES.includes(rule))).toBe(true);
    });
  });

  it('applies a template keeping the profile the company already filled', () => {
    const form = newAgent(t, { name: 'Bella' }, 1);
    form.settings.address = 'Rua A, 1';
    const beauty = TEMPLATES.find(template => template.key === 'beauty');

    const result = applyTemplate(t, form, beauty, { name: 'Bella' });

    expect(result.businessDescription).toBe(
      'AI_AGENT.TEMPLATES.beauty.ABOUT:Bella'
    );
    expect(result.instructions).toBe('AI_AGENT.TEMPLATES.beauty.INSTRUCTIONS');
    expect(result.settings).toMatchObject({
      address: 'Rua A, 1',
      businessType: 'beauty',
      rules: beauty.rules,
    });
    expect(result.settings.faq).toHaveLength(3);
    expect(form.settings.businessType).toBe('');
  });

  it('counts the parts left in brackets', () => {
    expect(
      countBrackets({
        businessDescription: 'Somos a [nome] em [cidade].',
        instructions: '',
        settings: { faq: [{ question: 'Prazo?', answer: '[prazo]' }] },
      })
    ).toBe(3);
    expect(countBrackets({ businessDescription: 'Tudo certo' })).toBe(0);
  });
});
