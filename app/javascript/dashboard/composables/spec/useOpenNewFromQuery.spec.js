import { defineComponent } from 'vue';
import { mount, flushPromises } from '@vue/test-utils';
import {
  OPEN_NEW_QUERY_KEY,
  useOpenNewFromQuery,
} from 'dashboard/composables/useOpenNewFromQuery';

const mocks = vi.hoisted(() => ({
  route: { query: {} },
  replace: vi.fn(),
}));

vi.mock('vue-router', () => ({
  useRoute: () => mocks.route,
  useRouter: () => ({ replace: mocks.replace }),
}));

const mountComposable = open => {
  mount(
    defineComponent({
      setup() {
        useOpenNewFromQuery(open);
      },
      template: '<div />',
    })
  );
};

describe('useOpenNewFromQuery', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    mocks.route = { query: {} };
  });

  it('stays idle when the create query param is absent', async () => {
    const open = vi.fn();
    mountComposable(open);
    await flushPromises();

    expect(open).not.toHaveBeenCalled();
    expect(mocks.replace).not.toHaveBeenCalled();
  });

  it('opens the dialog and drops the param so a reload does not reopen it', async () => {
    mocks.route = { query: { [OPEN_NEW_QUERY_KEY]: '1', page: '3' } };
    const open = vi.fn();
    mountComposable(open);
    await flushPromises();

    expect(open).toHaveBeenCalledTimes(1);
    expect(mocks.replace).toHaveBeenCalledWith({ query: { page: '3' } });
  });
});
