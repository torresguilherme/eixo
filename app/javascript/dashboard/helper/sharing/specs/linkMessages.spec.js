import {
  publicShareUrl,
  proposalShareOrigin,
  proposalShareParams,
  pixChargeShareParams,
} from '../linkMessages';

describe('sharing link messages', () => {
  describe('publicShareUrl', () => {
    it('joins the origin with the public path', () => {
      expect(publicShareUrl('/p/abc', 'https://app.test')).toBe(
        'https://app.test/p/abc'
      );
    });

    it('returns an empty string when there is no public path', () => {
      expect(publicShareUrl(undefined, 'https://app.test')).toBe('');
    });
  });

  describe('proposalShareOrigin', () => {
    afterEach(() => vi.unstubAllGlobals());

    it('uses the public host when the dashboard is open on another host', () => {
      vi.stubGlobal('chatwootConfig', { hostURL: 'https://crm.example.test/' });
      expect(proposalShareOrigin()).toBe('https://crm.example.test');
    });

    it('falls back to the dashboard origin when no host is configured', () => {
      vi.stubGlobal('chatwootConfig', {});
      expect(proposalShareOrigin()).toBe(window.location.origin);
    });
  });

  describe('proposalShareParams', () => {
    it('maps the number, title, formatted total and public link', () => {
      const params = proposalShareParams(
        {
          number: 'ORC-1',
          title: 'Mesa Aurora',
          total: 1200,
          currency: 'BRL',
          publicPath: '/p/token',
        },
        'https://app.test'
      );

      expect(params.number).toBe('ORC-1');
      expect(params.title).toBe('Mesa Aurora');
      expect(params.amount).toContain('1.200,00');
      expect(params.link).toBe('https://app.test/p/token');
    });
  });

  describe('pixChargeShareParams', () => {
    it('maps the formatted amount and the public link', () => {
      const params = pixChargeShareParams(
        { amount: 350, publicPath: '/pix/token' },
        'https://app.test'
      );

      expect(params.amount).toContain('350,00');
      expect(params.link).toBe('https://app.test/pix/token');
    });
  });
});
