import {
  summarizeDeals,
  computeStageBreakdown,
  computeAssigneeBreakdown,
  filterDealsByPeriod,
} from '../dealMetrics';

const buildDeal = overrides => ({
  status: 'open',
  value: 100,
  probability: 50,
  pipelineStageId: 1,
  createdAt: 1704067200, // 2024-01-01T00:00:00Z
  ...overrides,
});

describe('crm dealMetrics', () => {
  describe('summarizeDeals', () => {
    it('aggregates counts, values and weighted pipeline by status', () => {
      const summary = summarizeDeals([
        buildDeal({ status: 'open', value: 100, probability: 50 }),
        buildDeal({ status: 'open', value: 300, probability: 25 }),
        buildDeal({ status: 'won', value: 200 }),
        buildDeal({ status: 'lost', value: 50 }),
      ]);

      expect(summary).toEqual({
        total: 4,
        openCount: 2,
        wonCount: 1,
        lostCount: 1,
        openValue: 400,
        wonValue: 200,
        lostValue: 50,
        weightedValue: 125, // 100 * 0.5 + 300 * 0.25
        averageValue: 162.5,
        winRate: 50, // 1 won of 2 closed
      });
    });

    it('returns zeroed metrics for an empty list', () => {
      expect(summarizeDeals()).toMatchObject({
        total: 0,
        openCount: 0,
        openValue: 0,
        winRate: 0,
      });
    });
  });

  describe('computeStageBreakdown', () => {
    it('follows the stage order and tallies counts and values', () => {
      const stages = [{ id: 1 }, { id: 2 }, { id: 3 }];
      const rows = computeStageBreakdown(
        [
          buildDeal({ pipelineStageId: 1, value: 100 }),
          buildDeal({ pipelineStageId: 1, value: 50 }),
          buildDeal({ pipelineStageId: 3, value: 25 }),
        ],
        stages
      );

      expect(rows.map(row => row.stage.id)).toEqual([1, 2, 3]);
      expect(rows[0]).toMatchObject({ count: 2, value: 150 });
      expect(rows[1]).toMatchObject({ count: 0, value: 0 });
      expect(rows[2]).toMatchObject({ count: 1, value: 25 });
    });
  });

  describe('computeAssigneeBreakdown', () => {
    it('groups by owner and sorts by total value', () => {
      const rows = computeAssigneeBreakdown([
        buildDeal({ assigneeId: 1, assignee: { name: 'Ada' }, value: 100 }),
        buildDeal({ assigneeId: 2, assignee: { name: 'Linus' }, value: 500 }),
        buildDeal({ assigneeId: null, value: 20 }),
      ]);

      expect(rows.map(row => row.name)).toEqual(['Linus', 'Ada', null]);
      expect(rows[0]).toMatchObject({ id: 2, count: 1, value: 500 });
      expect(rows[2]).toMatchObject({ id: null, count: 1, value: 20 });
    });
  });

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
