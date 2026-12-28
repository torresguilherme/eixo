/* global axios */
import { computed, ref, watch } from 'vue';
import { useIntervalFn } from '@vueuse/core';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';

export const HOSTED_DEMO_CONTEXT = Symbol('hostedDemo');
export const HOSTED_DEMO_DATA_ROUTE = 'hosted_demo_data';
export const HOSTED_DEMO_STATUS = {
  ACTIVE: 'active',
  EXPORT_ONLY: 'export_only',
  EXPIRED: 'expired',
};
const STATUS_REFRESH_MS = 60_000;
const MILLISECONDS_IN_DAY = 86_400_000;

export const canOpenDemoRoute = (status, routeName) =>
  !status ||
  status === HOSTED_DEMO_STATUS.ACTIVE ||
  routeName === HOSTED_DEMO_DATA_ROUTE ||
  (status === HOSTED_DEMO_STATUS.EXPORT_ONLY &&
    routeName === 'settings_data_export_show');

export const demoDaysRemaining = ({ expires_at: expiry, server_time: now }) =>
  Math.max(
    0,
    Math.ceil((Date.parse(expiry) - Date.parse(now)) / MILLISECONDS_IN_DAY)
  );

export const useHostedDemo = accountId => {
  const demo = ref(null);
  const loaded = ref(false);
  const failed = ref(false);
  const { run, abort } = useAbortableRequest();
  const canExport = computed(() =>
    [HOSTED_DEMO_STATUS.ACTIVE, HOSTED_DEMO_STATUS.EXPORT_ONLY].includes(
      demo.value?.status
    )
  );
  const refresh = async () => {
    const id = accountId.value;
    if (!id) return;
    try {
      await run(async signal => {
        const { data } = await axios.get(`/api/v1/accounts/${id}/hosted_demo`, {
          signal,
        });
        if (!signal.aborted) demo.value = data;
      });
      if (id === accountId.value) failed.value = false;
    } catch (error) {
      if (id !== accountId.value) return;
      if (error.response?.status === 404) {
        demo.value = null;
        failed.value = false;
      } else {
        failed.value = true;
      }
    } finally {
      if (id === accountId.value) loaded.value = true;
    }
  };
  watch(
    accountId,
    () => {
      abort();
      demo.value = null;
      loaded.value = false;
      failed.value = false;
      refresh();
    },
    { immediate: true }
  );
  useIntervalFn(() => {
    if (demo.value || failed.value) refresh();
  }, STATUS_REFRESH_MS);
  return { demo, loaded, failed, canExport, refresh };
};
