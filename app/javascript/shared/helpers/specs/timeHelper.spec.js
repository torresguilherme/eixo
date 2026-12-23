import {
  dateFormat,
  dynamicTime,
  getDayDifferenceFromNow,
  hasOneDayPassed,
  messageStamp,
  messageTimestamp,
  relativeDayTimestamp,
  setRelativeTimeLocale,
  shortTimeAgo,
} from 'shared/helpers/timeHelper';

beforeEach(() => {
  process.env.TZ = 'UTC';
  vi.useFakeTimers('modern');
  const mockDate = new Date(Date.UTC(2023, 4, 5));
  vi.setSystemTime(mockDate);
  setRelativeTimeLocale('en');
});

afterEach(() => {
  vi.useRealTimers();
  setRelativeTimeLocale('en');
});

describe('#messageStamp', () => {
  it('returns correct value', () => {
    expect(messageStamp(1612971343)).toEqual('3:35 PM');
    expect(messageStamp(1612971343, 'LLL d, h:mm a')).toEqual(
      'Feb 10, 3:35 PM'
    );
  });
});

describe('#messageTimestamp', () => {
  it('should return the message date in the specified format if the message was sent in the current year', () => {
    expect(messageTimestamp(1680777464)).toEqual('Apr 6, 2023');
  });
  it('should return the message date and time in a different format if the message was sent in a different year', () => {
    expect(messageTimestamp(1612971343)).toEqual('Feb 10 2021, 3:35 PM');
  });

  describe('in Portuguese', () => {
    beforeEach(() => setRelativeTimeLocale('pt_BR'));

    it('puts the day first and uses a 24-hour clock', () => {
      // 2023-04-06 10:37:44 UTC
      expect(messageTimestamp(1680777464, 'LLL d, h:mm a')).toEqual(
        '6 de abr, 10:37'
      );
    });

    it('localizes the date of a message from another year', () => {
      expect(messageTimestamp(1612971343)).toEqual('10 de fev de 2021, 15:35');
    });
  });
});

describe('#relativeDayTimestamp', () => {
  // System time is mocked to May 5, 2023 00:00 UTC.
  const toUnix = date => Math.floor(date / 1000);

  it('returns the time for timestamps from today', () => {
    const today = toUnix(Date.UTC(2023, 4, 5, 15, 35, 0));
    expect(relativeDayTimestamp(today, 'Yesterday')).toEqual('3:35 PM');
  });

  it('returns the supplied label for timestamps from yesterday', () => {
    const yesterday = toUnix(Date.UTC(2023, 4, 4, 9, 0, 0));
    expect(relativeDayTimestamp(yesterday, 'Yesterday')).toEqual('Yesterday');
  });

  it('returns a day and month for older timestamps in the current year', () => {
    const earlierThisYear = toUnix(Date.UTC(2023, 1, 10, 12, 0, 0));
    expect(relativeDayTimestamp(earlierThisYear, 'Yesterday')).toEqual(
      'Feb 10'
    );
  });

  it('returns a full date for timestamps from a previous year', () => {
    const lastYear = toUnix(Date.UTC(2021, 1, 10, 12, 0, 0));
    expect(relativeDayTimestamp(lastYear, 'Yesterday')).toEqual('Feb 10, 2021');
  });
});

describe('#dynamicTime', () => {
  it('returns the relative time in English by default', () => {
    Date.now = vi.fn(() => new Date(Date.UTC(2023, 1, 14)).valueOf());
    expect(dynamicTime(1612971343)).toEqual('2 years ago');
  });

  it('returns the relative time in the active locale', () => {
    setRelativeTimeLocale('pt_BR');
    Date.now = vi.fn(() => new Date(Date.UTC(2023, 1, 14)).valueOf());
    expect(dynamicTime(1612971343)).toEqual('há 2 anos');
  });

  it('returns an empty string for missing input', () => {
    expect(dynamicTime(null)).toEqual('');
  });
});

describe('#dateFormat', () => {
  it('returns correct value', () => {
    expect(dateFormat(1612971343)).toEqual('Feb 10, 2021');
    expect(dateFormat(1612971343, 'LLL d, yyyy')).toEqual('Feb 10, 2021');
  });

  it('follows the dashboard language in Portuguese', () => {
    setRelativeTimeLocale('pt_BR');
    expect(dateFormat(1612971343)).toEqual('10 de fev de 2021');
    expect(dateFormat(1612971343, 'h:mm a')).toEqual('15:35');
    expect(dateFormat(1612971343, 'EEEE, MMM d')).toEqual(
      'quarta-feira, 10 de fev'
    );
    expect(dateFormat(1612971343, 'MMM d, yyyy HH:mm')).toEqual(
      '10 de fev de 2021, 15:35'
    );
  });
});

describe('#shortTimeAgo', () => {
  // System time is mocked to May 5, 2023 00:00 UTC.
  const NOW = Date.UTC(2023, 4, 5) / 1000;
  const days = n => n * 24 * 60 * 60;

  it('returns now for timestamps under a minute', () => {
    expect(shortTimeAgo(NOW - 30)).toEqual('now');
  });

  it('returns compact minutes, hours, days, months and years', () => {
    expect(shortTimeAgo(NOW - 12 * 60)).toEqual('12m');
    expect(shortTimeAgo(NOW - 2 * 60 * 60)).toEqual('2h');
    expect(shortTimeAgo(NOW - days(3))).toEqual('3d');
    expect(shortTimeAgo(NOW - days(60))).toEqual('2mo');
    expect(shortTimeAgo(NOW - days(4 * 365))).toEqual('4y');
  });

  it('spells out the relative sense when asked', () => {
    expect(shortTimeAgo(NOW - days(3), true)).toEqual('3d ago');
  });

  it('localizes the compact form and the now label', () => {
    setRelativeTimeLocale('pt_BR');
    expect(shortTimeAgo(NOW - 30)).toEqual('agora');
    expect(shortTimeAgo(NOW - days(3), true)).toEqual('há 3d');
  });

  it('returns an empty string for missing input', () => {
    expect(shortTimeAgo(null)).toEqual('');
  });
});

describe('#getDayDifferenceFromNow', () => {
  it('returns 0 for timestamps from today', () => {
    // Mock current date: May 5, 2023
    const now = new Date(Date.UTC(2023, 4, 5, 12, 0, 0)); // 12:00 PM
    const todayTimestamp = Math.floor(now.getTime() / 1000); // Same day

    expect(getDayDifferenceFromNow(now, todayTimestamp)).toEqual(0);
  });

  it('returns 2 for timestamps from 2 days ago', () => {
    const now = new Date(Date.UTC(2023, 4, 5, 12, 0, 0)); // May 5, 2023
    const twoDaysAgoTimestamp = Math.floor(
      new Date(Date.UTC(2023, 4, 3, 10, 0, 0)).getTime() / 1000
    ); // May 3, 2023

    expect(getDayDifferenceFromNow(now, twoDaysAgoTimestamp)).toEqual(2);
  });

  it('returns 7 for timestamps from a week ago', () => {
    const now = new Date(Date.UTC(2023, 4, 5, 12, 0, 0)); // May 5, 2023
    const weekAgoTimestamp = Math.floor(
      new Date(Date.UTC(2023, 3, 28, 8, 0, 0)).getTime() / 1000
    ); // April 28, 2023

    expect(getDayDifferenceFromNow(now, weekAgoTimestamp)).toEqual(7);
  });

  it('returns 30 for timestamps from a month ago', () => {
    const now = new Date(Date.UTC(2023, 4, 5, 12, 0, 0)); // May 5, 2023
    const monthAgoTimestamp = Math.floor(
      new Date(Date.UTC(2023, 3, 5, 12, 0, 0)).getTime() / 1000
    ); // April 5, 2023

    expect(getDayDifferenceFromNow(now, monthAgoTimestamp)).toEqual(30);
  });

  it('handles edge case with different times on same day', () => {
    const now = new Date(Date.UTC(2023, 4, 5, 23, 59, 59)); // May 5, 2023 11:59:59 PM
    const morningTimestamp = Math.floor(
      new Date(Date.UTC(2023, 4, 5, 0, 0, 1)).getTime() / 1000
    ); // May 5, 2023 12:00:01 AM

    expect(getDayDifferenceFromNow(now, morningTimestamp)).toEqual(0);
  });

  it('handles cross-month boundaries correctly', () => {
    const now = new Date(Date.UTC(2023, 4, 1, 12, 0, 0)); // May 1, 2023
    const lastMonthTimestamp = Math.floor(
      new Date(Date.UTC(2023, 3, 30, 12, 0, 0)).getTime() / 1000
    ); // April 30, 2023

    expect(getDayDifferenceFromNow(now, lastMonthTimestamp)).toEqual(1);
  });

  it('handles cross-year boundaries correctly', () => {
    const now = new Date(Date.UTC(2023, 0, 2, 12, 0, 0)); // January 2, 2023
    const lastYearTimestamp = Math.floor(
      new Date(Date.UTC(2022, 11, 31, 12, 0, 0)).getTime() / 1000
    ); // December 31, 2022

    expect(getDayDifferenceFromNow(now, lastYearTimestamp)).toEqual(2);
  });
});

describe('#hasOneDayPassed', () => {
  beforeEach(() => {
    // Mock current date: May 5, 2023, 12:00 PM UTC (1683288000)
    const mockDate = new Date(1683288000 * 1000);
    vi.setSystemTime(mockDate);
  });

  it('returns false for timestamps from today', () => {
    // Same day, different time - May 5, 2023 8:00 AM UTC
    const todayTimestamp = 1683273600;

    expect(hasOneDayPassed(todayTimestamp)).toBe(false);
  });

  it('returns false for timestamps from yesterday (less than 24 hours)', () => {
    // Yesterday but less than 24 hours ago - May 4, 2023 6:00 PM UTC (18 hours ago)
    const yesterdayTimestamp = 1683230400;

    expect(hasOneDayPassed(yesterdayTimestamp)).toBe(false);
  });

  it('returns true for timestamps from exactly 1 day ago', () => {
    // Exactly 24 hours ago - May 4, 2023 12:00 PM UTC
    const oneDayAgoTimestamp = 1683201600;

    expect(hasOneDayPassed(oneDayAgoTimestamp)).toBe(true);
  });

  it('returns true for timestamps from more than 1 day ago', () => {
    // 2 days ago - May 3, 2023 10:00 AM UTC
    const twoDaysAgoTimestamp = 1683108000;

    expect(hasOneDayPassed(twoDaysAgoTimestamp)).toBe(true);
  });

  it('returns true for timestamps from a week ago', () => {
    // 7 days ago - April 28, 2023 8:00 AM UTC
    const weekAgoTimestamp = 1682668800;

    expect(hasOneDayPassed(weekAgoTimestamp)).toBe(true);
  });

  it('returns true for null timestamp (defensive check)', () => {
    expect(hasOneDayPassed(null)).toBe(true);
  });

  it('returns true for undefined timestamp (defensive check)', () => {
    expect(hasOneDayPassed(undefined)).toBe(true);
  });

  it('returns true for zero timestamp (defensive check)', () => {
    expect(hasOneDayPassed(0)).toBe(true);
  });

  it('returns true for empty string timestamp (defensive check)', () => {
    expect(hasOneDayPassed('')).toBe(true);
  });

  it('handles cross-month boundaries correctly', () => {
    // Set current time to May 1, 2023 12:00 PM UTC (1682942400)
    const mayFirst = new Date(1682942400 * 1000);
    vi.setSystemTime(mayFirst);

    // April 29, 2023 12:00 PM UTC (1682769600) - 2 days ago, crossing month boundary
    const crossMonthTimestamp = 1682769600;

    expect(hasOneDayPassed(crossMonthTimestamp)).toBe(true);
  });

  it('handles cross-year boundaries correctly', () => {
    // Set current time to January 2, 2023 12:00 PM UTC (1672660800)
    const newYear = new Date(1672660800 * 1000);
    vi.setSystemTime(newYear);

    // December 30, 2022 12:00 PM UTC (1672401600) - 3 days ago, crossing year boundary
    const crossYearTimestamp = 1672401600;

    expect(hasOneDayPassed(crossYearTimestamp)).toBe(true);
  });
});
