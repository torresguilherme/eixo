import { FINANCE_VIEWS, periodRange } from '../constants';

describe('periodRange', () => {
  it('covers whole months, across the turn of the year', () => {
    const january = new Date(2027, 0, 15);
    expect(periodRange('last_month', january)).toEqual({
      startDate: '2026-12-01',
      endDate: '2026-12-31',
    });
    expect(periodRange('this_month', new Date(2028, 1, 29))).toEqual({
      startDate: '2028-02-01',
      endDate: '2028-02-29',
    });
    expect(periodRange('next_30_days', new Date(2026, 11, 23))).toEqual({
      startDate: '2026-12-23',
      endDate: '2027-01-22',
    });
  });

  it('leaves the dates open for the whole history', () => {
    expect(periodRange('all')).toEqual({ startDate: '', endDate: '' });
  });
});

describe('FINANCE_VIEWS', () => {
  it('splits open entries by the side of the money', () => {
    const filters = Object.fromEntries(
      FINANCE_VIEWS.map(view => [view.value, view.filters])
    );
    expect(filters.receivable).toEqual({ kind: 'income', status: 'planned' });
    expect(filters.payable).toEqual({ kind: 'expense', status: 'planned' });
  });
});
