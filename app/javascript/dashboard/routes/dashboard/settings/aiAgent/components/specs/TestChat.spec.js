import { mount, flushPromises } from '@vue/test-utils';
import TestChat from '../TestChat.vue';

vi.mock('vue-i18n', () => ({
  useI18n: () => ({
    t: (key, params) => (params ? `${key}:${JSON.stringify(params)}` : key),
    te: () => true,
  }),
}));

const ButtonStub = {
  props: ['label', 'disabled', 'type'],
  template:
    '<button :type="type || \'button\'" :disabled="disabled" @click="$emit(\'click\')">{{ label }}</button>',
};

const answer = (reply, memory) => ({
  reply,
  handoff: false,
  handoffReason: '',
  memory,
  diagnostics: {
    calls: 2,
    regenerations: 1,
    latencyMs: 1830,
    inputTokens: 900,
    outputTokens: 40,
    sources: ['C1'],
    changedFacts: ['name'],
    codes: ['unverified_amount'],
  },
});

const mountChat = runPreview =>
  mount(TestChat, {
    props: { canTest: true, runPreview, agentName: 'Lia' },
    global: { stubs: { Button: ButtonStub } },
  });

const say = async (wrapper, text) => {
  await wrapper.find('input').setValue(text);
  await wrapper.find('form').trigger('submit');
  await flushPromises();
};

describe('TestChat', () => {
  it('keeps what the agent learned between test messages', async () => {
    const memory = { facts: { name: { value: 'Ana' } }, state: {} };
    const runPreview = vi
      .fn()
      .mockResolvedValueOnce(answer('Oi, Ana!', memory))
      .mockResolvedValueOnce(answer('Claro!', memory));
    const wrapper = mountChat(runPreview);

    await say(wrapper, 'Sou a Ana');
    await say(wrapper, 'Pode ajudar?');

    expect(runPreview.mock.calls[0][1]).toBeNull();
    expect(runPreview.mock.calls[1][1]).toBe(memory);
    expect(runPreview.mock.calls[1][0]).toHaveLength(3);
  });

  it('forgets the test conversation on restart', async () => {
    const runPreview = vi
      .fn()
      .mockResolvedValue(answer('Oi!', { facts: {}, state: {} }));
    const wrapper = mountChat(runPreview);

    await say(wrapper, 'Oi');
    await wrapper
      .findAll('button')
      .find(button => button.text() === 'AI_AGENT.TEST.RESTART')
      .trigger('click');
    await say(wrapper, 'Oi de novo');

    expect(runPreview.mock.calls[1][1]).toBeNull();
    expect(runPreview.mock.calls[1][0]).toHaveLength(1);
  });

  it('can replay consecutive customer messages in a single turn', async () => {
    const runPreview = vi.fn().mockResolvedValue(answer('Entendi.', null));
    const wrapper = mountChat(runPreview);

    await wrapper.find('input').setValue('Olá');
    await wrapper
      .findAll('button')
      .find(button => button.text() === 'AI_AGENT.CENTRAL.LAB.QUEUE')
      .trigger('click');
    await say(wrapper, 'Preciso de uma caixa');

    expect(runPreview).toHaveBeenCalledOnce();
    expect(runPreview.mock.calls[0][0]).toEqual([
      { role: 'user', content: 'Olá' },
      { role: 'user', content: 'Preciso de uma caixa' },
    ]);
  });

  it('renders untrusted simulated output as text', async () => {
    const text = '<img src="bad" onerror="alert(1)">';
    const wrapper = mountChat(vi.fn().mockResolvedValue(answer(text, null)));

    await say(wrapper, 'Oi');

    expect(wrapper.text()).toContain(text);
    expect(wrapper.find('img').exists()).toBe(false);
  });

  it('does not restore an answer received after resetting the test', async () => {
    let resolve;
    const wrapper = mountChat(
      vi.fn(
        () =>
          new Promise(done => {
            resolve = done;
          })
      )
    );

    await say(wrapper, 'Oi');
    await wrapper
      .findAll('button')
      .find(button => button.text() === 'AI_AGENT.TEST.RESTART')
      .trigger('click');
    resolve(answer('Resposta antiga', null));
    await flushPromises();

    expect(wrapper.text()).not.toContain('Resposta antiga');
  });

  it('shows how the answer was made on request', async () => {
    const wrapper = mountChat(vi.fn().mockResolvedValue(answer('Oi!', null)));

    await say(wrapper, 'Oi');
    expect(wrapper.find('dl').exists()).toBe(false);
    await wrapper
      .findAll('button')
      .find(button => button.text() === 'AI_AGENT.TEST.DETAILS')
      .trigger('click');

    const details = wrapper.find('dl').text();
    expect(details).toContain('AI_AGENT.TEST.DIAG.SECONDS:{"value":"1.8"}');
    expect(details).toContain('"input":900');
    expect(details).toContain('"count":1');
    expect(details).toContain('C1');
    expect(details).toContain('AI_AGENT.RUNS.CHECKS.UNVERIFIED_AMOUNT');
  });
});
