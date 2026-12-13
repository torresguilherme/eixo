import {
  isSetupReminderSnoozed,
  snoozeSetupReminder,
  SETUP_REMINDER_SNOOZE_DAYS,
} from '../setupReminder';

const DAY = 24 * 60 * 60 * 1000;

describe('setupReminder', () => {
  // A tiny in-memory localStorage, so the spec doesn't depend on the runtime
  // providing one.
  beforeEach(() => {
    const items = new Map();
    vi.stubGlobal('localStorage', {
      getItem: key => (items.has(key) ? items.get(key) : null),
      setItem: (key, value) => items.set(key, String(value)),
      clear: () => items.clear(),
    });
  });

  afterEach(() => vi.unstubAllGlobals());

  it('is not snoozed until the admin asks to be reminded later', () => {
    expect(isSetupReminderSnoozed(1)).toBe(false);
  });

  it('hides the notice for a few days, then shows it again', () => {
    const now = Date.UTC(2026, 11, 12);
    snoozeSetupReminder(1, SETUP_REMINDER_SNOOZE_DAYS, now);

    expect(isSetupReminderSnoozed(1, now + DAY)).toBe(true);
    expect(
      isSetupReminderSnoozed(1, now + (SETUP_REMINDER_SNOOZE_DAYS + 1) * DAY)
    ).toBe(false);
  });

  it('snoozes each account on its own', () => {
    snoozeSetupReminder(1);

    expect(isSetupReminderSnoozed(1)).toBe(true);
    expect(isSetupReminderSnoozed(2)).toBe(false);
  });
});
