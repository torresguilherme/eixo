import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
// What a pipeline card highlights about a deal, from the `boardInsights` the
// deals index sends (time in stage, next open task) and the deal itself.

const DAY = 24 * 60 * 60 * 1000;

// A deal this long in the same stage is flagged as stalled.
export const STALLED_AFTER_DAYS = 14;

const startOfDay = date => {
  const day = new Date(date);
  day.setHours(0, 0, 0, 0);
  return day.getTime();
};

export const daysInStage = (stageEnteredAt, now = Date.now()) => {
  if (!stageEnteredAt) return null;
  return Math.max(0, Math.floor((now - stageEnteredAt * 1000) / DAY));
};

// overdue | today | upcoming | none
export const taskState = (dueAt, now = Date.now()) => {
  if (!dueAt) return 'none';
  const due = dueAt * 1000;
  if (due < now && startOfDay(due) < startOfDay(now)) return 'overdue';
  if (startOfDay(due) === startOfDay(now))
    return due < now ? 'overdue' : 'today';
  return 'upcoming';
};

export const isCloseDatePast = (expectedCloseDate, now = Date.now()) => {
  if (!expectedCloseDate) return false;
  const [year, month, day] = String(expectedCloseDate).split('-').map(Number);
  if (!year || !month || !day) return false;
  return new Date(year, month - 1, day).getTime() < startOfDay(now);
};

export const dealCardInsights = (deal, now = Date.now()) => {
  const insights = deal?.boardInsights || {};
  const isOpen = deal?.status === 'open';
  const days = daysInStage(insights.stageEnteredAt, now);
  return {
    daysInStage: days,
    isStalled: isOpen && days !== null && days >= STALLED_AFTER_DAYS,
    nextTaskTitle: insights.nextTaskTitle || '',
    nextTaskDueAt: insights.nextTaskDueAt || null,
    nextTaskState: isOpen ? taskState(insights.nextTaskDueAt, now) : 'none',
    openTasksCount: insights.openTasksCount || 0,
    needsNextStep: isOpen && deal?.boardInsights && !insights.openTasksCount,
    closeDatePast: isOpen && isCloseDatePast(deal?.expectedCloseDate, now),
    // The linked conversation that moved last: its channel and activity.
    lastConversation: insights.lastConversation || null,
  };
};

export const dealAttentionReasons = insights => [
  ...(insights.nextTaskState === 'overdue' ? ['overdue'] : []),
  ...(insights.closeDatePast ? ['close_date'] : []),
  ...(insights.needsNextStep ? ['no_next_step'] : []),
  ...(insights.isStalled ? ['stalled'] : []),
];

export const matchesDealReview = (deal, review, now) => {
  if (deal.status !== 'open') return false;
  if (review === 'open') return true;

  const reasons = dealAttentionReasons(dealCardInsights(deal, now));
  if (review === 'attention') return reasons.length > 0;
  if (review === 'overdue') {
    return reasons.includes('overdue') || reasons.includes('close_date');
  }
  return reasons.includes(review);
};

// Short day + month for the card ("15 de dez."). Dates without time
// ("2026-12-15") are read as local days, not UTC midnight.
export const shortCardDate = value => {
  if (!value) return '';
  let date;
  if (typeof value === 'number') date = new Date(value * 1000);
  else {
    const [year, month, day] = String(value).split('-').map(Number);
    date = new Date(year, (month || 1) - 1, day || 1);
  }
  if (Number.isNaN(date.getTime())) return '';
  return date.toLocaleDateString(interfaceLocale(), {
    day: 'numeric',
    month: 'short',
  });
};
