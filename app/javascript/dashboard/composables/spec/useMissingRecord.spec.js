import { useMissingRecord } from '../useMissingRecord';
import { useAlert } from 'dashboard/composables';

const replace = vi.fn();
vi.mock('vue-router', () => ({ useRouter: () => ({ replace }) }));
vi.mock('vue-i18n', () => ({ useI18n: () => ({ t: key => key }) }));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

describe('useMissingRecord', () => {
  it('says the record could not be opened and goes to the list without keeping the dead link', () => {
    useMissingRecord().leaveMissingRecord({ name: 'contacts_dashboard_index' });

    expect(useAlert).toHaveBeenCalledWith('COMMON.RECORD_NOT_FOUND');
    expect(replace).toHaveBeenCalledWith({ name: 'contacts_dashboard_index' });
  });
});
