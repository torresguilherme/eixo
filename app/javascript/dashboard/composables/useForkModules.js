import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { usePolicy } from 'dashboard/composables/usePolicy';

// EIXO fork navigation groups mapped to the feature flag that guards their
// routes. Keep this in sync with the `meta.featureFlag` of each routes file.
export const FORK_MODULE_FLAGS = {
  CRM: FEATURE_FLAGS.CRM_PIPELINE,
  Catalog: FEATURE_FLAGS.CATALOG,
  Tracking: FEATURE_FLAGS.TRACKING,
  Proposals: FEATURE_FLAGS.PROPOSALS,
  Pix: FEATURE_FLAGS.PIX,
  Finance: FEATURE_FLAGS.FINANCE,
  Calendar: FEATURE_FLAGS.CALENDAR,
  Consultations: FEATURE_FLAGS.CONSULTATIONS,
};

// The fork modules are part of the core and free on every installation type:
// they are never paywalled, so only the account feature flag (chosen by the
// installation owner) and the user role decide whether they are shown.
const FORK_MODULE_PERMISSIONS = ['administrator', 'agent'];

export function useForkModules() {
  const { checkPermissions, isFeatureFlagEnabled } = usePolicy();

  const isForkModuleEnabled = featureFlag =>
    checkPermissions(FORK_MODULE_PERMISSIONS) &&
    isFeatureFlagEnabled(featureFlag);

  return { isForkModuleEnabled };
}
