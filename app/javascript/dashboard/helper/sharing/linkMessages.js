import { formatProposalCurrency } from 'dashboard/helper/proposals/constants';
import { formatPixCurrency } from 'dashboard/helper/pix/constants';

// Public pages live at a relative path (`/p/:token`, `/pix/:token`). WhatsApp
// recipients need an absolute link, so the conversation origin is prepended.
export const publicShareUrl = (publicPath, origin = '') => {
  if (!publicPath) return '';
  return `${origin}${publicPath}`;
};

export const proposalShareOrigin = () =>
  (window.chatwootConfig?.hostURL || window.location.origin).replace(/\/$/, '');

// Values interpolated into PROPOSALS.SHARE.MESSAGE.
export const proposalShareParams = (proposal, origin) => ({
  number: proposal?.number || '',
  title: proposal?.title || '',
  amount: formatProposalCurrency(proposal?.total, proposal?.currency),
  link: publicShareUrl(proposal?.publicPath, origin),
});

// Values interpolated into PIX.SHARE.MESSAGE.
export const pixChargeShareParams = (charge, origin) => ({
  amount: formatPixCurrency(charge?.amount),
  link: publicShareUrl(charge?.publicPath, origin),
});
