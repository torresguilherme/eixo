import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAlert } from 'dashboard/composables';

/**
 * For pages opened from an old link: the record was deleted, merged or the person
 * lost access to it. Says so and goes to the list, instead of an empty form.
 */
export function useMissingRecord() {
  const { t } = useI18n();
  const router = useRouter();

  const leaveMissingRecord = listRoute => {
    useAlert(t('COMMON.RECORD_NOT_FOUND'));
    return router.replace(listRoute);
  };

  return { leaveMissingRecord };
}
