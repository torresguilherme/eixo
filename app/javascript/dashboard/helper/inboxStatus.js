// Health of a connected inbox, shared by the channel hub and the inbox list.
//
// A channel can be:
// - `reconnect`  — its token/authorization expired, so it needs a new OAuth/QR
//                  handshake before it can receive messages again.
// - `stale`      — connected, but no conversation activity for a long time, so
//                  it is probably not reaching anyone.
// - `connected`  — everything looks fine.
//
// The labels come from INBOX_MGMT.CONNECTED.* and are resolved by the caller, so
// this stays free of i18n and easy to test.

const DAY_IN_MS = 24 * 60 * 60 * 1000;

// A connected channel that has not seen a conversation in this many days is
// flagged as quiet. Chosen to ignore normal weekend lulls.
export const STALE_ACTIVITY_DAYS = 14;

export const INBOX_STATUS = {
  CONNECTED: 'connected',
  RECONNECT: 'reconnect',
  STALE: 'stale',
};

// Whole days between a timestamp and now, or null when there is no timestamp.
export const daysSince = (timestamp, now = Date.now()) => {
  if (!timestamp) return null;
  const then = new Date(timestamp).getTime();
  if (Number.isNaN(then)) return null;
  return Math.floor((now - then) / DAY_IN_MS);
};

// The most recent inbox activity. Channels with no conversations yet have none,
// so they stay "connected" rather than being flagged as quiet.
const lastActivityAt = inbox => inbox.last_message_activity_at;

export const getInboxStatus = (inbox, now = Date.now()) => {
  if (inbox.reauthorization_required === true) {
    return { status: INBOX_STATUS.RECONNECT, tone: 'amber', days: null };
  }

  const days = daysSince(lastActivityAt(inbox), now);
  if (days !== null && days >= STALE_ACTIVITY_DAYS) {
    return { status: INBOX_STATUS.STALE, tone: 'slate', days };
  }

  return { status: INBOX_STATUS.CONNECTED, tone: 'teal', days };
};
