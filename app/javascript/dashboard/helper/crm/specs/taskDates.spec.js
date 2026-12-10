import { defaultDueInput, fromLocalInput, toLocalInput } from '../taskDates';

describe('task dates', () => {
  it('round-trips a timestamp through the datetime-local value', () => {
    const unix = Math.floor(new Date(2026, 11, 10, 14, 30).getTime() / 1000);

    expect(toLocalInput(unix)).toBe('2026-12-10T14:30');
    expect(new Date(fromLocalInput('2026-12-10T14:30')).getTime()).toBe(
      unix * 1000
    );
  });

  it('defaults new tasks to tomorrow at 9:00', () => {
    expect(defaultDueInput(new Date(2026, 11, 31, 18, 0))).toBe(
      '2027-01-01T09:00'
    );
  });

  it('handles empty values', () => {
    expect(toLocalInput(null)).toBe('');
    expect(fromLocalInput('')).toBeNull();
  });
});
