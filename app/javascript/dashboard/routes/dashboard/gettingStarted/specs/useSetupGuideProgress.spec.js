import { defineComponent, ref } from 'vue';
import { createStore } from 'vuex';
import { createPinia, setActivePinia } from 'pinia';
import { usePixChargesStore } from 'dashboard/stores/pix/charges';
import { mount } from '@vue/test-utils';
import { createRouter, createMemoryHistory } from 'vue-router';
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

const buildStore = (disabledFlags = []) =>
  createStore({
    modules: {
      accounts: {
        namespaced: true,
        getters: {
          isFeatureEnabledonAccount: () => (_id, flag) =>
            !disabledFlags.includes(flag),
        },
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

const mountProgress = (
  accountOverrides = {},
  plugins = [buildStore()],
  locale = 'pt_BR'
) => {
  const account = ref({
    id: 1,
    locale,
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
    { global: { plugins } }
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

  it('completes the profile once the onboarding is finished, without a site', () => {
    expect(mountProgress({ website: '' }).wrapper.vm.statusFor('account')).toBe(
      'done'
    );
    expect(
      mountProgress({
        website: '',
        onboarding_step: 'account_details',
      }).wrapper.vm.statusFor('account')
    ).toBe('pending');
  });

  it('lists the pending steps with the essential ones first', () => {
    const { wrapper } = mountProgress();
    const ids = wrapper.vm.pendingSteps.map(step => step.id);

    // pix is the only essential step still pending (account and crm are
    // done); the team is recommended, finance is skipped.
    expect(ids[0]).toBe('pix');
    expect(ids).toContain('agents');
    expect(ids).not.toContain('finance');
    expect(ids).not.toContain('inbox');
    expect(wrapper.vm.pendingEssentialSteps.map(step => step.id)).toEqual([
      'pix',
    ]);
  });

  it('detects the Pix step from the configured receiver', () => {
    const pinia = createPinia();
    setActivePinia(pinia);
    usePixChargesStore().receiver = { configured: true, pixKey: 'k' };

    const { wrapper } = mountProgress({}, [buildStore(), pinia]);
    expect(wrapper.vm.statusFor('pix')).toBe('done');
    // Leave the other cases without Pinia, as on screens without it.
    setActivePinia(undefined);
  });

  it('leaves Pix out of the guide for accounts outside Brazil', () => {
    const { wrapper } = mountProgress({}, [buildStore()], 'en');
    const ids = wrapper.vm.sections.flatMap(section =>
      section.steps.map(step => step.id)
    );
    expect(ids).not.toContain('pix');
    expect(wrapper.vm.progress.total).toBe(13);
  });

  it('leaves out the steps whose module is off for the account', () => {
    const router = createRouter({
      history: createMemoryHistory(),
      routes: [
        {
          path: '/app/accounts/:accountId/pix',
          name: 'pix_index',
          component: { template: '<div />' },
          meta: { featureFlag: 'pix' },
        },
      ],
    });
    const { wrapper } = mountProgress({}, [buildStore(['pix']), router]);
    const ids = wrapper.vm.sections.flatMap(section =>
      section.steps.map(step => step.id)
    );
    expect(ids).not.toContain('pix');
    expect(ids).toContain('crm');
  });

  it('counts only done steps in the progress total', () => {
    const { wrapper } = mountProgress();
    const { done, total } = wrapper.vm.progress;

    // account, inbox, labels and crm are done; skipped and pending don't count.
    expect(done).toBe(4);
    expect(total).toBe(14);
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
