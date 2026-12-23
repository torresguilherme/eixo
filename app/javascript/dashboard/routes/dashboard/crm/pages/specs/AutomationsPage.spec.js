import { mount } from '@vue/test-utils';
import AutomationsPage from '../AutomationsPage.vue';

const toggle = vi.fn();
const flows = [
  { id: 1, name: 'Boas-vindas', active: true, steps: [{}] },
  { id: 2, name: 'Retomada', active: false, steps: [] },
];

vi.mock('dashboard/stores/crm/automationFlows', () => ({
  useCrmAutomationFlowsStore: () => ({
    getFlows: flows,
    getUIFlags: {},
    get: vi.fn(),
    toggle,
  }),
}));
vi.mock('vue-router', () => ({ useRoute: vi.fn(), useRouter: vi.fn() }));
vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));

describe('AutomationsPage', () => {
  const mountPage = () =>
    mount(AutomationsPage, {
      global: {
        stubs: {
          ModulePageLayout: { template: '<div><slot /></div>' },
          ConfirmButton: true,
        },
      },
    });

  it('says in words whether each flow is on', () => {
    const [on, off] = mountPage().findAll('article');

    expect(on.text()).toContain('CRM.AUTOMATIONS.FORM.ACTIVE');
    expect(on.get('[role=switch]').attributes('aria-checked')).toBe('true');
    expect(off.text()).toContain('CRM.AUTOMATIONS.FORM.INACTIVE');
    expect(off.get('[role=switch]').attributes('aria-checked')).toBe('false');
  });

  it('turns a flow on or off from the list', async () => {
    await mountPage().findAll('[role=switch]')[1].trigger('click');

    expect(toggle).toHaveBeenCalledWith(flows[1]);
  });
});
