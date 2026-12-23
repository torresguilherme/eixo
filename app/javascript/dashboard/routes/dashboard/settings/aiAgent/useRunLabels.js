import { useI18n } from 'vue-i18n';

// Why an answer was handed over, skipped or refused, in words. A code these texts do not
// cover (or a reason the model wrote) is shown as it came.
export const useRunLabels = () => {
  const { t, te } = useI18n();
  const known = (group, code) => {
    const key = `AI_AGENT.RUNS.${group}.${String(code).toUpperCase()}`;
    return te(key) ? t(key) : code;
  };

  return {
    reasonText: code => known('REASONS', code),
    checksText: codes => codes.map(code => known('CHECKS', code)).join(', '),
  };
};
