import { nextTick, onMounted } from 'vue';
import { useRoute, useRouter } from 'vue-router';

// Query key used by the guided setup ("Primeiros passos") when it links a
// pending step to a list screen. The target screen opens its create dialog on
// mount, so the admin lands straight on the form instead of the empty list.
export const OPEN_NEW_QUERY_KEY = 'new';

// Runs at mount: when the page was reached with `?new=1`, opens the create
// dialog and drops the param so refreshing or sharing the URL doesn't reopen
// it.
export function useOpenNewFromQuery(open) {
  const route = useRoute();
  const router = useRouter();

  onMounted(async () => {
    if (route.query[OPEN_NEW_QUERY_KEY] !== '1') return;

    await nextTick();
    open();

    const query = { ...route.query };
    delete query[OPEN_NEW_QUERY_KEY];
    router.replace({ query });
  });
}
