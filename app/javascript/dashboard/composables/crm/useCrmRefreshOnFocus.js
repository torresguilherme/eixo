import { useEventListener, useThrottleFn } from '@vueuse/core';

const REFRESH_THROTTLE_MS = 2000;

/**
 * Refreshes CRM data when the user returns to the tab (window focus or
 * visibilitychange), so a board or list left open does not silently go stale.
 * Full realtime updates over ActionCable remain a larger follow-up; this keeps
 * the common "switch away and come back" case fresh without background polling.
 *
 * @param {() => void} refresh
 */
export function useCrmRefreshOnFocus(refresh) {
  const refreshIfVisible = () => {
    if (document.visibilityState === 'visible') refresh();
  };

  // Returning to the tab fires focus and visibilitychange; refresh once. No
  // trailing call, so a refresh cannot fire after the page has unmounted.
  const throttledRefresh = useThrottleFn(
    refreshIfVisible,
    REFRESH_THROTTLE_MS,
    false
  );
  useEventListener(window, 'focus', throttledRefresh);
  useEventListener(document, 'visibilitychange', throttledRefresh);
}
