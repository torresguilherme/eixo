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
