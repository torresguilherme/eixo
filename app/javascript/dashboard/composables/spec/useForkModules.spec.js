import { FEATURE_FLAGS, PREMIUM_FEATURES } from 'dashboard/featureFlags';
import { FORK_MODULE_FLAGS, useForkModules } from '../useForkModules';

const policyState = vi.hoisted(() => ({
  hasPermissions: true,
  enabledFlags: [],
}));

vi.mock('dashboard/composables/usePolicy', () => ({
  usePolicy: () => ({
    checkPermissions: () => policyState.hasPermissions,
    isFeatureFlagEnabled: flag => policyState.enabledFlags.includes(flag),
  }),
}));

describe('useForkModules', () => {
  beforeEach(() => {
    policyState.hasPermissions = true;
    policyState.enabledFlags = [];
  });

  it('never treats an EIXO module as a premium feature', () => {
    Object.values(FORK_MODULE_FLAGS).forEach(flag => {
      expect(PREMIUM_FEATURES).not.toContain(flag);
    });
  });

  it('shows a module when its account flag is enabled', () => {
    policyState.enabledFlags = [FEATURE_FLAGS.PIX];
    const { isForkModuleEnabled } = useForkModules();

    expect(isForkModuleEnabled(FEATURE_FLAGS.PIX)).toBe(true);
  });

  it('hides a module the owner switched off', () => {
    policyState.enabledFlags = [FEATURE_FLAGS.PIX];
    const { isForkModuleEnabled } = useForkModules();

    expect(isForkModuleEnabled(FEATURE_FLAGS.CRM_PIPELINE)).toBe(false);
  });

  it('hides modules from users without an allowed role', () => {
    policyState.hasPermissions = false;
    policyState.enabledFlags = [FEATURE_FLAGS.PIX];
    const { isForkModuleEnabled } = useForkModules();

    expect(isForkModuleEnabled(FEATURE_FLAGS.PIX)).toBe(false);
  });
});
