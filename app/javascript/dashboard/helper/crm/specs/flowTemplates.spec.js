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
