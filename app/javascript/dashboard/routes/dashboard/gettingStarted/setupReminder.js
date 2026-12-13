import { useRouter } from 'vue-router';

// "Remind me later" for the setup notices. Setup is never mandatory: hiding
// the notice snoozes it on this browser for a few days, then it comes back
// while essential steps are still pending.
export const SETUP_REMINDER_SNOOZE_DAYS = 3;
const DAY_MS = 24 * 60 * 60 * 1000;

const storageKey = accountId => `eixo.setupReminder.${accountId}`;

export const isSetupReminderSnoozed = (accountId, now = Date.now()) => {
  try {
    const until = Number(window.localStorage.getItem(storageKey(accountId)));
    return Boolean(until) && until > now;
  } catch {
    return false;
  }
};

export const snoozeSetupReminder = (
  accountId,
  days = SETUP_REMINDER_SNOOZE_DAYS,
  now = Date.now()
) => {
  try {
    window.localStorage.setItem(
      storageKey(accountId),
      String(now + days * DAY_MS)
    );
  } catch {
    // Private mode or full storage: the notice just shows again next time.
  }
};

// Opens a guide step where the work happens. A pending step lands on its
// create flow (when it has one), so "Configurar" doesn't stop on an empty list.
export function useOpenSetupStep(accountId, statusFor) {
  const router = useRouter();

  return step => {
    const isDone = statusFor(step.id) === 'done';
    const shouldCreate = !isDone && (step.openRouteName || step.openQuery);

    router.push({
      name:
        shouldCreate && step.openRouteName
          ? step.openRouteName
          : step.routeName,
      params: { accountId: accountId.value },
      query: shouldCreate && step.openQuery ? step.openQuery : {},
    });
  };
}
