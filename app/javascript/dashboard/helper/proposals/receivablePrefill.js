// The finance entry an accepted proposal suggests: a planned income for its
// total, tied to its deal. Plain data only, because it travels in the
// browser history state, which cannot hold Vue reactive objects.
export const receivablePrefill = proposal => {
  const deal = proposal?.deal?.id
    ? { id: proposal.deal.id, name: proposal.deal.name }
    : null;
  return {
    kind: 'income',
    status: 'planned',
    amount: proposal?.total ?? '',
    description: proposal?.title || '',
    dealId: deal?.id ?? '',
    deal,
  };
};
