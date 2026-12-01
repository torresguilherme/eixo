import { filterDealsByPeriod } from '../dealPeriodFilter';

const buildDeal = overrides => ({
  status: 'open',
  value: 100,
  probability: 50,
  pipelineStageId: 1,
  createdAt: 1704067200, // 2024-01-01T00:00:00Z
  ...overrides,
});

describe('crm dealPeriodFilter', () => {
  describe('filterDealsByPeriod', () => {
    it('returns the same list when no bounds are set', () => {
      const deals = [buildDeal(), buildDeal()];
      expect(filterDealsByPeriod(deals, {})).toBe(deals);
    });

    it('filters inclusively on the createdAt timestamp', () => {
      const deals = [
        buildDeal({ createdAt: 1704067200 }), // Jan 1 2024
        buildDeal({ createdAt: 1706745600 }), // Feb 1 2024
        buildDeal({ createdAt: 1709251200 }), // Mar 1 2024
      ];

      expect(filterDealsByPeriod(deals, { from: '2024-02-01' })).toHaveLength(
        2
      );
      expect(filterDealsByPeriod(deals, { to: '2024-02-01' })).toHaveLength(2);
      expect(
        filterDealsByPeriod(deals, { from: '2024-02-01', to: '2024-02-01' })
      ).toHaveLength(1);
    });

    it('treats a date-only `to` bound as the end of that day', () => {
      const midDay = new Date('2024-02-01T10:00:00Z').getTime() / 1000;
      const deals = [buildDeal({ createdAt: midDay })];

      expect(filterDealsByPeriod(deals, { to: '2024-02-01' })).toHaveLength(1);
      expect(filterDealsByPeriod(deals, { to: '2024-01-31' })).toHaveLength(0);
    });
  });
});
