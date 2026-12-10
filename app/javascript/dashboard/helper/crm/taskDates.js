const pad = value => String(value).padStart(2, '0');

// Value for an <input type="datetime-local"> from a Unix timestamp (seconds),
// in the browser's time zone.
export const toLocalInput = unixSeconds => {
  if (!unixSeconds) return '';
  const date = new Date(unixSeconds * 1000);
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`;
};

export const fromLocalInput = value =>
  value ? new Date(value).toISOString() : null;

// New tasks default to tomorrow at 9:00, the usual "call back tomorrow".
export const defaultDueInput = (now = new Date()) => {
  const date = new Date(now);
  date.setDate(date.getDate() + 1);
  date.setHours(9, 0, 0, 0);
  return toLocalInput(Math.floor(date.getTime() / 1000));
};
