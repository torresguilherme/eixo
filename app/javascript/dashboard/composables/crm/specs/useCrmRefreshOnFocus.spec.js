import { mount } from '@vue/test-utils';
import { defineComponent } from 'vue';
import { useCrmRefreshOnFocus } from '../useCrmRefreshOnFocus';

const setVisibility = state => {
  Object.defineProperty(document, 'visibilityState', {
    configurable: true,
    get: () => state,
  });
};

const mountWithRefresh = refresh => {
  const component = defineComponent({
    setup() {
      useCrmRefreshOnFocus(refresh);
      return () => null;
    },
  });
  return mount(component);
};

describe('useCrmRefreshOnFocus', () => {
  it('refreshes when the window regains focus while the tab is visible', () => {
    setVisibility('visible');
    const refresh = vi.fn();
    mountWithRefresh(refresh);

    window.dispatchEvent(new Event('focus'));

    expect(refresh).toHaveBeenCalledTimes(1);
  });

  it('does not refresh while the document is hidden', () => {
    setVisibility('hidden');
    const refresh = vi.fn();
    mountWithRefresh(refresh);

    window.dispatchEvent(new Event('focus'));

    expect(refresh).not.toHaveBeenCalled();
  });
});
