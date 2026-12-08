import {
  getInboxStatus,
  daysSince,
  INBOX_STATUS,
  STALE_ACTIVITY_DAYS,
} from '../inboxStatus';

const DAY = 24 * 60 * 60 * 1000;
const NOW = new Date('2026-12-07T12:00:00Z').getTime();

describe('inboxStatus', () => {
  describe('daysSince', () => {
    it('returns null without a timestamp', () => {
      expect(daysSince(null, NOW)).toBeNull();
      expect(daysSince(undefined, NOW)).toBeNull();
    });

    it('returns null for an invalid timestamp', () => {
      expect(daysSince('not-a-date', NOW)).toBeNull();
    });

    it('counts whole days', () => {
      expect(daysSince(new Date(NOW - 3 * DAY), NOW)).toBe(3);
      expect(daysSince(new Date(NOW), NOW)).toBe(0);
    });
  });

  describe('getInboxStatus', () => {
    it('flags an inbox that needs reauthorization as reconnect', () => {
      const status = getInboxStatus(
        {
          reauthorization_required: true,
          last_message_activity_at: new Date(NOW),
        },
        NOW
      );

      expect(status).toEqual({
        status: INBOX_STATUS.RECONNECT,
        tone: 'amber',
        days: null,
      });
    });

    it('flags a connected inbox with recent activity as connected', () => {
      const status = getInboxStatus(
        {
          last_message_activity_at: new Date(NOW - 2 * DAY).toISOString(),
        },
        NOW
      );

      expect(status.status).toBe(INBOX_STATUS.CONNECTED);
      expect(status.tone).toBe('teal');
    });

    it('flags a quiet inbox past the threshold as stale with the day count', () => {
      const status = getInboxStatus(
        {
          last_message_activity_at: new Date(
            NOW - STALE_ACTIVITY_DAYS * DAY
          ).toISOString(),
        },
        NOW
      );

      expect(status.status).toBe(INBOX_STATUS.STALE);
      expect(status.tone).toBe('slate');
      expect(status.days).toBe(STALE_ACTIVITY_DAYS);
    });

    it('does not flag a channel that has no conversations yet', () => {
      expect(getInboxStatus({}, NOW).status).toBe(INBOX_STATUS.CONNECTED);
      expect(
        getInboxStatus({ last_message_activity_at: null }, NOW).status
      ).toBe(INBOX_STATUS.CONNECTED);
    });
  });
});
