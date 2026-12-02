import { DEFAULT_TRACKING_CURRENCY } from 'dashboard/helper/tracking/constants';

// `budget`, `spend` and `investment` are non-null decimal columns that default to
// 0, so blank inputs must be sent as 0 and not as null (which the model rejects).
const toCurrencyAmount = value => {
  if (value === '' || value === null || value === undefined) return 0;
  const parsed = Number(value);
  return Number.isNaN(parsed) ? 0 : parsed;
};

export const buildCampaignPayload = form => ({
  tracking_campaign: {
    name: form.name,
    provider: form.provider || null,
    objective: form.objective || null,
    status: form.status || null,
    budget: toCurrencyAmount(form.budget),
    spend: toCurrencyAmount(form.spend),
    currency: form.currency || DEFAULT_TRACKING_CURRENCY,
    start_date: form.startDate || null,
    end_date: form.endDate || null,
    utm_source: form.utmSource || null,
    utm_medium: form.utmMedium || null,
    utm_campaign: form.utmCampaign || null,
    is_paid: Boolean(form.isPaid),
  },
});

// The API expects a snake_case body nested under `tracking_link`.
export const buildLinkPayload = form => ({
  tracking_link: {
    name: form.name,
    source: form.source || null,
    medium: form.medium || null,
    campaign: form.campaign || null,
    content: form.content || null,
    term: form.term || null,
    message: form.message || null,
    whatsapp_number: form.whatsappNumber || null,
    investment: toCurrencyAmount(form.investment),
    active: Boolean(form.active),
    tracking_campaign_id: form.trackingCampaignId || null,
  },
});
