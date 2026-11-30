import { CRM_DEAL_STATUSES } from 'dashboard/helper/crm/constants';

const dealValue = deal => Number(deal?.value) || 0;
const sumValues = deals =>
  deals.reduce((total, deal) => total + dealValue(deal), 0);

export const summarizeDeals = (deals = []) => {
  const open = deals.filter(deal => deal.status === CRM_DEAL_STATUSES.OPEN);
  const won = deals.filter(deal => deal.status === CRM_DEAL_STATUSES.WON);
  const lost = deals.filter(deal => deal.status === CRM_DEAL_STATUSES.LOST);
  const closedCount = won.length + lost.length;

  const weightedValue = open.reduce(
    (total, deal) =>
      total + dealValue(deal) * ((Number(deal.probability) || 0) / 100),
    0
  );

  return {
    total: deals.length,
    openCount: open.length,
    wonCount: won.length,
    lostCount: lost.length,
    openValue: sumValues(open),
    wonValue: sumValues(won),
    lostValue: sumValues(lost),
    weightedValue,
    averageValue: deals.length ? sumValues(deals) / deals.length : 0,
    winRate: closedCount ? (won.length / closedCount) * 100 : 0,
  };
};

export const computeStageBreakdown = (deals = [], stages = []) =>
  stages.map(stage => {
    const stageDeals = deals.filter(deal => deal.pipelineStageId === stage.id);
    return {
      stage,
      count: stageDeals.length,
      value: sumValues(stageDeals),
    };
  });

export const computeAssigneeBreakdown = (deals = []) => {
  const groups = new Map();

  deals.forEach(deal => {
    const key = deal.assigneeId || 'unassigned';
    if (!groups.has(key)) {
      groups.set(key, {
        id: deal.assigneeId || null,
        name: deal.assignee?.name || null,
        count: 0,
        value: 0,
      });
    }
    const group = groups.get(key);
    group.count += 1;
    group.value += dealValue(deal);
  });

  return Array.from(groups.values()).sort((a, b) => b.value - a.value);
};

// Filtering by period is done client side because the deals index has no date
// range parameter. A date-only `to` bound covers the whole selected day, so the
// comparison runs up to the end of that day.
const endOfDay = value =>
  /^\d{4}-\d{2}-\d{2}$/.test(value)
    ? new Date(`${value}T23:59:59.999Z`).getTime()
    : new Date(value).getTime();

export const filterDealsByPeriod = (deals = [], { from, to } = {}) => {
  if (!from && !to) return deals;

  const fromTime = from ? new Date(from).getTime() : null;
  const toTime = to ? endOfDay(to) : null;

  return deals.filter(deal => {
    const createdAt = (Number(deal.createdAt) || 0) * 1000;
    if (fromTime && createdAt < fromTime) return false;
    if (toTime && createdAt > toTime) return false;
    return true;
  });
};
