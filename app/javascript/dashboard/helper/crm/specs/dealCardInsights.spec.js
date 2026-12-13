import {
  daysInStage,
  taskState,
  isCloseDatePast,
  dealCardInsights,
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

describe('shortCardDate', () => {
  it('reads plain dates as local days', async () => {
    const { shortCardDate } = await import('../dealCardInsights');
    expect(shortCardDate('2026-12-15')).toContain('15');
    expect(shortCardDate(null)).toBe('');
  });
});
