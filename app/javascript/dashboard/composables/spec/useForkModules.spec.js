import { FEATURE_FLAGS, PREMIUM_FEATURES } from 'dashboard/featureFlags';
import { FORK_MODULE_FLAGS, useForkModules } from '../useForkModules';

const policyState = vi.hoisted(() => ({
  hasPermissions: true,
  permissions: ['agent'],
  enabledFlags: [],
}));

vi.mock('dashboard/composables/usePolicy', () => ({
  usePolicy: () => ({
    checkPermissions: required =>
      policyState.hasPermissions &&
      required.some(item => policyState.permissions.includes(item)),
    isFeatureFlagEnabled: flag => policyState.enabledFlags.includes(flag),
  }),
}));

describe('useForkModules', () => {
  beforeEach(() => {
    policyState.hasPermissions = true;
    policyState.permissions = ['agent'];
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

  it('shows Finance to an agent only with the permission', () => {
    policyState.enabledFlags = [FEATURE_FLAGS.FINANCE];
    const { isForkModuleEnabled } = useForkModules();
    expect(isForkModuleEnabled(FEATURE_FLAGS.FINANCE)).toBe(false);
    policyState.permissions = ['agent', 'finance_view'];
    expect(isForkModuleEnabled(FEATURE_FLAGS.FINANCE)).toBe(true);
    policyState.permissions = ['administrator'];
    expect(isForkModuleEnabled(FEATURE_FLAGS.FINANCE)).toBe(true);
  });
});
