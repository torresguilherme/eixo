import { FEATURE_FLAGS } from 'dashboard/featureFlags';
import { INSTALLATION_TYPES } from 'dashboard/constants/installationTypes';
import { usePolicy } from 'dashboard/composables/usePolicy';

// EIXO CRM fork navigation groups mapped to the feature flag that guards their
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

// The fork routes share the same permissions and installation types, so the
// sidebar and the conversation actions can reuse this single gate.
const FORK_MODULE_PERMISSIONS = ['administrator', 'agent'];
const FORK_MODULE_INSTALLATION_TYPES = [
  INSTALLATION_TYPES.CLOUD,
  INSTALLATION_TYPES.ENTERPRISE,
];

export function useForkModules() {
  const { shouldShow } = usePolicy();

  const isForkModuleEnabled = featureFlag =>
    shouldShow(
      featureFlag,
      FORK_MODULE_PERMISSIONS,
      FORK_MODULE_INSTALLATION_TYPES
    );

  return { isForkModuleEnabled };
}
