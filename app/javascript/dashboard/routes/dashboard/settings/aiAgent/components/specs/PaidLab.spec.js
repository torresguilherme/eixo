import { flushPromises, mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import AiAgentsAPI from 'dashboard/api/aiAgents';
import PaidLab from '../PaidLab.vue';

vi.mock('dashboard/api/aiAgents', () => ({ default: { runPaidLab: vi.fn() } }));

withFullI18n();

describe('PaidLab', () => {
  it('shows how the amount was worked out and why a draft was held back', async () => {
    const line = {
      name: 'Lamp',
      quantity: 3,
      unit_price: '26.00',
      amount: '78.00',
    };
    AiAgentsAPI.runPaidLab.mockResolvedValue({
      data: {
        payload: {
          reply: 'It comes to 78.',
          diagnostics: {
            codes: ['uncalculated_total'],
            calculations: [
              { status: 'complete', total: '78.00', lines: [line] },
            ],
          },
        },
      },
    });
    const wrapper = mount(PaidLab, {
      props: { agentId: 1, version: 'published' },
    });
    await wrapper.get('textarea').setValue('3 lamps');
    await wrapper.get('input[type=checkbox]').setValue(true);
    await wrapper.get('form').trigger('submit');
    await flushPromises();

    const text = wrapper.get('[role="status"]').text();
    expect(text).toContain('It comes to 78.');
    expect(text).toContain('total EIXO did not work out');
    expect(text).toContain('Lamp');
    expect(text).toContain('78.00');
  });
});
