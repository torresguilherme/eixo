import { ref } from 'vue';
import { useAbortableRequest } from './useAbortableRequest';

export function useListLoad() {
  const { run } = useAbortableRequest();
  const isPending = ref(true);
  const loadError = ref(null);

  const load = (request, { silent = false } = {}) => {
    if (!silent) isPending.value = true;

    return run(async signal => {
      try {
        await request(signal);
        if (!signal.aborted) loadError.value = null;
      } catch (error) {
        if (!signal.aborted) {
          const status =
            error?.response?.status ?? error?.cause?.response?.status;
          loadError.value = status === 403 ? 'forbidden' : 'failed';
        }
      } finally {
        if (!signal.aborted) isPending.value = false;
      }
    });
  };

  return { isPending, loadError, load };
}
