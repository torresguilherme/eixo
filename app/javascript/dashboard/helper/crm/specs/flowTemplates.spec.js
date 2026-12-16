import { flowTemplates } from '../flowTemplates';

// A stand-in translate function: it echoes the key so assertions can match the structure the
// builder would receive without pulling in the i18n runtime.
const t = key => key;

describe('flowTemplates', () => {
  it('offers a set of ready-made templates', () => {
    expect(flowTemplates.length).toBeGreaterThan(0);
    flowTemplates.forEach(template => {
      expect(template).toEqual(
        expect.objectContaining({
          key: expect.any(String),
          titleKey: expect.any(String),
          eventName: expect.any(String),
          build: expect.any(Function),
        })
      );
    });
  });

  it('builds a step list for every template', () => {
    flowTemplates.forEach(template => {
      const steps = template.build(t);
      expect(steps.length).toBeGreaterThan(0);
      steps.forEach(step => {
        expect(step).toEqual(
          expect.objectContaining({
            kind: expect.any(String),
            payload: expect.any(Object),
          })
        );
      });
    });
  });

  it('uses the proposal deadline to create an internal task for services and sales', () => {
    const template = flowTemplates.find(
      item => item.key === 'unanswered_proposal'
    );

    expect(template.segments).toEqual(['services', 'sales']);
    expect(template.eventName).toBe('proposal_unanswered');
    expect(template.build(t).map(step => step.kind)).toEqual(['action', 'end']);
    expect(template.build(t)[0].payload.action_name).toBe('create_task');
  });

  it('resolves message content through the translate function', () => {
    const welcome = flowTemplates.find(template => template.key === 'welcome');
    const [greeting] = welcome.build(t);

    expect(greeting.kind).toBe('message');
    expect(greeting.payload.content).toBe(
      'CRM.AUTOMATIONS.TEMPLATES.WELCOME.GREETING'
    );
  });

  it('builds the qualify template with an if step and two branches', () => {
    const qualify = flowTemplates.find(
      template => template.key === 'quick_qualify'
    );
    const condition = qualify.build(t).find(step => step.kind === 'if');

    expect(condition.payload.conditions).toHaveLength(1);
    expect(condition.payload.then.length).toBeGreaterThan(0);
    expect(condition.payload.else.length).toBeGreaterThan(0);
  });
});

describe('flowTemplates branching and closing templates', () => {
  it('branches the qualify template on the budget button the contact picked', () => {
    const qualify = flowTemplates.find(
      template => template.key === 'quick_qualify'
    );
    const steps = qualify.build(t);
    const ask = steps.find(step => step.kind === 'ask');
    const condition = steps.find(step => step.kind === 'if');

    expect(ask.payload.content_type).toBe('input_select');
    expect(ask.payload.target.name).toBe('orcamento');
    expect(ask.payload.items.map(item => item.value)).toEqual([
      'baixo',
      'medio',
      'alto',
    ]);
    expect(condition.payload.condition_source).toBe('variable');
    expect(condition.payload.conditions[0].attribute_key).toBe('orcamento');
  });

  it('starts the after-sale and win-back templates on won and lost deals', () => {
    const eventFor = key =>
      flowTemplates.find(template => template.key === key).eventName;

    expect(eventFor('after_sale')).toBe('deal_won');
    expect(eventFor('win_back')).toBe('deal_lost');
  });

  it('passes the contact name as a Liquid token, not inside the translation', () => {
    const calls = [];
    const recordingT = (key, params) => {
      calls.push({ key, params });
      return key;
    };
    flowTemplates
      .find(template => template.key === 'after_sale')
      .build(recordingT);

    const message = calls.find(call => call.key.endsWith('AFTER_SALE.MESSAGE'));
    expect(message.params).toEqual({ name: '{{contact.first_name}}' });
  });
});
