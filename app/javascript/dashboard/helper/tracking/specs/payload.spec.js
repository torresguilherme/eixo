import { buildCampaignPayload, buildLinkPayload } from '../payload';

describe('tracking payload', () => {
  describe('buildCampaignPayload', () => {
    it('sends blank budget and spend as 0 instead of null', () => {
      const { tracking_campaign: payload } = buildCampaignPayload({
        name: 'Campanha',
        budget: '',
        spend: null,
        currency: '',
      });

      expect(payload.budget).toBe('0');
      expect(payload.spend).toBe('0');
      expect(payload.currency).toBe('BRL');
    });

    it('keeps numeric budget/spend and maps the optional fields', () => {
      const { tracking_campaign: payload } = buildCampaignPayload({
        name: 'Campanha',
        provider: 'meta_ads',
        objective: 'whatsapp',
        status: 'active',
        budget: '1000',
        spend: 250.5,
        currency: 'BRL',
        startDate: '2026-01-01',
        utmCampaign: 'e2e',
        isPaid: true,
      });

      expect(payload).toEqual({
        name: 'Campanha',
        provider: 'meta_ads',
        objective: 'whatsapp',
        status: 'active',
        budget: '1000.00',
        spend: '250.50',
        currency: 'BRL',
        start_date: '2026-01-01',
        end_date: null,
        utm_source: null,
        utm_medium: null,
        utm_campaign: 'e2e',
        is_paid: true,
      });
    });
  });

  describe('buildLinkPayload', () => {
    it('sends a blank investment as 0 instead of null', () => {
      const { tracking_link: payload } = buildLinkPayload({
        name: 'Link',
        investment: '',
        whatsappNumber: '5561991870277',
      });

      expect(payload.investment).toBe('0');
      expect(payload.whatsapp_number).toBe('5561991870277');
    });

    it('coerces a numeric investment and maps the optional fields', () => {
      const { tracking_link: payload } = buildLinkPayload({
        name: 'Link',
        source: 'whatsapp',
        medium: 'social',
        campaign: 'novembro',
        investment: '250.5',
        message: 'Olá',
        trackingCampaignId: 2,
      });

      expect(payload).toEqual({
        name: 'Link',
        source: 'whatsapp',
        medium: 'social',
        campaign: 'novembro',
        content: null,
        term: null,
        message: 'Olá',
        whatsapp_number: null,
        investment: '250.50',
        active: false,
        tracking_campaign_id: 2,
      });
    });
  });
});
