import { defineComponent, ref } from 'vue';
import { createStore } from 'vuex';
import { mount } from '@vue/test-utils';
import { useSetupGuideProgress } from '../useSetupGuideProgress';
import { useAlert } from 'dashboard/composables';

vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

const updateSetupGuide = vi.fn();
const inboxesGet = vi.fn();
const agentsGet = vi.fn();
const teamsGet = vi.fn();
const labelsGet = vi.fn();
const portalsIndex = vi.fn();

const buildStore = () =>
  createStore({
    modules: {
      accounts: {
        namespaced: true,
        actions: { updateSetupGuide },
      },
      inboxes: {
        namespaced: true,
        getters: { getInboxes: () => [{ id: 1 }] },
        actions: { get: inboxesGet },
      },
      agents: {
        namespaced: true,
        // Only the current admin: the "invite your team" step is still pending.
        getters: { getAgents: () => [{ id: 1 }] },
        actions: { get: agentsGet },
      },
      teams: {
        namespaced: true,
        getters: { getTeams: () => [] },
        actions: { get: teamsGet },
      },
      labels: {
        namespaced: true,
        getters: { getLabels: () => [{ id: 3 }] },
        actions: { get: labelsGet },
      },
      portals: {
        namespaced: true,
        getters: { count: () => 0 },
        actions: { index: portalsIndex },
      },
    },
  });

const mountProgress = (accountOverrides = {}) => {
  const account = ref({
    custom_attributes: {
      website: 'acme.com',
      setup_guide: { configured: ['crm'], skipped: ['finance'] },
      ...accountOverrides,
    },
  });

  const wrapper = mount(
    defineComponent({
      setup() {
        return { ...useSetupGuideProgress(account) };
      },
      template: '<div />',
    }),
    { global: { plugins: [buildStore()] } }
  );

  return { wrapper, account };
};

describe('useSetupGuideProgress', () => {
  beforeEach(() => vi.clearAllMocks());

  it('marks steps done when configured, skipped, or auto-detected', () => {
    const { wrapper } = mountProgress();

    expect(wrapper.vm.statusFor('account')).toBe('done'); // website present
    expect(wrapper.vm.statusFor('inbox')).toBe('done'); // inboxes getter
    expect(wrapper.vm.statusFor('crm')).toBe('done'); // explicitly configured
    expect(wrapper.vm.statusFor('finance')).toBe('skipped');
    expect(wrapper.vm.statusFor('catalog')).toBe('pending');
  });

  it('detects the agent step only once there is more than the admin', () => {
    const { wrapper } = mountProgress();
    expect(wrapper.vm.statusFor('agents')).toBe('pending');
  });

  it('lists the pending steps with the essential ones first', () => {
    const { wrapper } = mountProgress();
    const ids = wrapper.vm.pendingSteps.map(step => step.id);

    // agents is the only essential step still pending (account, inbox and crm
    // are done); finance is skipped, so it is not pending.
    expect(ids[0]).toBe('agents');
    expect(ids).not.toContain('finance');
    expect(ids).not.toContain('inbox');
    expect(wrapper.vm.pendingEssentialSteps.map(step => step.id)).toEqual([
      'agents',
    ]);
  });

  it('counts only done steps in the progress total', () => {
    const { wrapper } = mountProgress();
    const { done, total } = wrapper.vm.progress;

    // account, inbox, labels and crm are done; skipped and pending don't count.
    expect(done).toBe(4);
    expect(total).toBe(13);
  });

  it('records a configured step', async () => {
    const { wrapper } = mountProgress();
    await wrapper.vm.markConfigured('catalog');

    expect(updateSetupGuide).toHaveBeenCalledWith(expect.anything(), {
      step_id: 'catalog',
      status: 'configured',
    });
  });

  it('resumes a skipped step back to pending', async () => {
    const { wrapper } = mountProgress();
    await wrapper.vm.toggleStep('finance');

    expect(updateSetupGuide).toHaveBeenCalledWith(expect.anything(), {
      step_id: 'finance',
      status: 'pending',
    });
  });

  it('skips a pending step', async () => {
    const { wrapper } = mountProgress();
    await wrapper.vm.toggleStep('catalog');

    expect(updateSetupGuide).toHaveBeenCalledWith(expect.anything(), {
      step_id: 'catalog',
      status: 'skipped',
    });
  });

  it('alerts instead of throwing when saving progress fails', async () => {
    updateSetupGuide.mockRejectedValueOnce(new Error('network'));
    const { wrapper } = mountProgress();

    await wrapper.vm.markConfigured('catalog');

    expect(useAlert).toHaveBeenCalledWith('SETUP_GUIDE.ERROR');
  });

  it('refreshes every detection source', async () => {
    const { wrapper } = mountProgress();
    await wrapper.vm.refreshDetection();

    expect(inboxesGet).toHaveBeenCalled();
    expect(agentsGet).toHaveBeenCalled();
    expect(teamsGet).toHaveBeenCalled();
    expect(labelsGet).toHaveBeenCalled();
    expect(portalsIndex).toHaveBeenCalled();
    expect(wrapper.vm.isRefreshing).toBe(false);
  });
});
