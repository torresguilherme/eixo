import { useListLoad } from '../useListLoad';
import { throwErrorMessage } from 'dashboard/store/utils/api';

describe('useListLoad', () => {
  it('distinguishes permission errors from a failure and clears the error after retry', async () => {
    const { isPending, loadError, load } = useListLoad();
    expect(isPending.value).toBe(true);

    await load(() => {
      throwErrorMessage({ response: { status: 403 } });
    });
    expect(loadError.value).toBe('forbidden');
    expect(isPending.value).toBe(false);

    await load(() => Promise.reject(new Error('Network unavailable')));
    expect(loadError.value).toBe('failed');

    const retry = load(() => Promise.resolve([]));
    expect(isPending.value).toBe(true);
    await retry;
    expect(isPending.value).toBe(false);
    expect(loadError.value).toBeNull();
  });

  it('ignores an error from a superseded search after the new search completes', async () => {
    const { isPending, loadError, load } = useListLoad();
    let failFirst;
    let firstSignal;
    const first = load(signal => {
      firstSignal = signal;
      return new Promise((_, reject) => {
        failFirst = reject;
      });
    });

    await load(() => Promise.resolve([]));
    expect(firstSignal.aborted).toBe(true);
    failFirst(new Error('Late response'));
    await first;

    expect(isPending.value).toBe(false);
    expect(loadError.value).toBeNull();
  });
});
