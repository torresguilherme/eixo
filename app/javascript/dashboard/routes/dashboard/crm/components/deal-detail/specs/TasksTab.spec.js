import { mount, flushPromises } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import TasksTab from '../TasksTab.vue';

const mockGet = vi.fn();
const mockCreate = vi.fn();
const mockComplete = vi.fn();
const mockReopen = vi.fn();

vi.mock('dashboard/api/crm/tasks', () => ({
  default: {
    get: (...args) => mockGet(...args),
    create: (...args) => mockCreate(...args),
    complete: (...args) => mockComplete(...args),
    reopen: (...args) => mockReopen(...args),
  },
}));

vi.mock('dashboard/composables/crm/useCrmRelationOptions', () => ({
  useCrmRelationOptions: () => ({
    uiFlags: { value: {} },
    loadOptions: vi.fn().mockResolvedValue([{ value: 7, label: 'Agent' }]),
  }),
}));

withFullI18n();

const mountTab = () => mount(TasksTab, { props: { dealId: 1 } });

describe('TasksTab', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    mockGet.mockResolvedValue({ data: { payload: [] } });
  });

  it('renders the fetched tasks', async () => {
    mockGet.mockResolvedValue({
      data: {
        payload: [
          {
            id: 1,
            title: 'Call the customer',
            status: 'open',
            due_at: null,
            assignee: null,
          },
        ],
      },
    });

    const wrapper = mountTab();
    await flushPromises();

    expect(wrapper.text()).toContain('Call the customer');
  });

  it('shows the empty state when the deal has no tasks', async () => {
    const wrapper = mountTab();
    await flushPromises();

    expect(wrapper.text()).toContain('No tasks yet');
  });

  it('creates a task from the form', async () => {
    mockCreate.mockResolvedValue({ data: { payload: {} } });

    const wrapper = mountTab();
    await flushPromises();

    await wrapper.find('input').setValue('Send the contract');
    await wrapper.findAll('button').at(-1).trigger('click');
    await flushPromises();

    expect(mockCreate).toHaveBeenCalledWith(
      1,
      expect.objectContaining({
        task: expect.objectContaining({ title: 'Send the contract' }),
      })
    );
  });

  it('completes an open task', async () => {
    mockGet.mockResolvedValue({
      data: { payload: [{ id: 9, title: 'Follow up', status: 'open' }] },
    });
    mockComplete.mockResolvedValue({ data: { payload: {} } });

    const wrapper = mountTab();
    await flushPromises();

    await wrapper.findAll('button').at(-1).trigger('click');
    await flushPromises();

    expect(mockComplete).toHaveBeenCalledWith(1, 9);
  });
});
