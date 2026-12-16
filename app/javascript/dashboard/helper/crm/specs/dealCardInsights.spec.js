import {
  daysInStage,
  taskState,
  isCloseDatePast,
  dealCardInsights,
  matchesDealReview,
} from '../dealCardInsights';

const NOW = new Date(2026, 11, 12, 15, 0).getTime();
const seconds = date => Math.floor(date.getTime() / 1000);

describe('dealCardInsights', () => {
  it('counts whole days in the stage', () => {
    expect(daysInStage(seconds(new Date(2026, 11, 9, 15, 0)), NOW)).toBe(3);
    expect(daysInStage(null, NOW)).toBeNull();
  });

  it('classifies the next task by its due date', () => {
    expect(taskState(seconds(new Date(2026, 11, 11, 9, 0)), NOW)).toBe(
      'overdue'
    );
    expect(taskState(seconds(new Date(2026, 11, 12, 18, 0)), NOW)).toBe(
      'today'
    );
    expect(taskState(seconds(new Date(2026, 11, 12, 9, 0)), NOW)).toBe(
      'overdue'
    );
    expect(taskState(seconds(new Date(2026, 11, 15, 9, 0)), NOW)).toBe(
      'upcoming'
    );
    expect(taskState(null, NOW)).toBe('none');
  });

  it('flags a past expected close date', () => {
    expect(isCloseDatePast('2026-12-11', NOW)).toBe(true);
    expect(isCloseDatePast('2026-12-12', NOW)).toBe(false);
    expect(isCloseDatePast(null, NOW)).toBe(false);
  });

  it('flags stalled open deals without a next step', () => {
    const deal = {
      status: 'open',
      expectedCloseDate: '2026-12-01',
      boardInsights: {
        stageEnteredAt: seconds(new Date(2026, 10, 20)),
        openTasksCount: 0,
      },
    };

    expect(dealCardInsights(deal, NOW)).toMatchObject({
      isStalled: true,
      needsNextStep: true,
      closeDatePast: true,
      nextTaskState: 'none',
    });
  });

  it('does not nag about closed deals', () => {
    const deal = {
      status: 'won',
      expectedCloseDate: '2026-12-01',
      boardInsights: { stageEnteredAt: seconds(new Date(2026, 10, 1)) },
    };

    expect(dealCardInsights(deal, NOW)).toMatchObject({
      isStalled: false,
      needsNextStep: false,
      closeDatePast: false,
    });
  });
});

describe('matchesDealReview', () => {
  it('finds each reason separately when the same deal has several problems', () => {
    const deal = {
      status: 'open',
      expectedCloseDate: '2026-12-11',
      boardInsights: {
        openTasksCount: 0,
        stageEnteredAt: seconds(new Date(2026, 10, 27)),
      },
    };
    expect(matchesDealReview(deal, 'attention', NOW)).toBe(true);
    expect(matchesDealReview(deal, 'overdue', NOW)).toBe(true);
    expect(matchesDealReview(deal, 'stalled', NOW)).toBe(true);
    expect(matchesDealReview(deal, 'no_next_step', NOW)).toBe(true);
  });

  it('keeps a healthy open deal visible in a stage review and excludes closed deals', () => {
    const healthy = {
      status: 'open',
      boardInsights: {
        openTasksCount: 1,
        stageEnteredAt: seconds(new Date(2026, 11, 10)),
        nextTaskDueAt: seconds(new Date(2026, 11, 13)),
      },
    };
    expect(matchesDealReview(healthy, 'open', NOW)).toBe(true);
    expect(matchesDealReview(healthy, 'attention', NOW)).toBe(false);
    expect(matchesDealReview({ ...healthy, status: 'lost' }, 'open', NOW)).toBe(
      false
    );
  });
});

describe('shortCardDate', () => {
  it('reads plain dates as local days', async () => {
    const { shortCardDate } = await import('../dealCardInsights');
    expect(shortCardDate('2026-12-15')).toContain('15');
    expect(shortCardDate(null)).toBe('');
  });
});
