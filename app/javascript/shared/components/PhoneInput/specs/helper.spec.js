import { getPhoneCodeByTimezone } from 'timezone-phone-codes';
import ct from 'countries-and-timezones';
import {
  getActiveCountryCode,
  getActiveDialCode,
  FALLBACK_COUNTRY_CODE,
  FALLBACK_DIAL_CODE,
} from '../helper';

vi.mock('timezone-phone-codes', () => ({ getPhoneCodeByTimezone: vi.fn() }));
vi.mock('countries-and-timezones', () => ({
  default: { getCountryForTimezone: vi.fn() },
}));

describe('PhoneInput helper', () => {
  it("uses the country of the browser's time zone", () => {
    getPhoneCodeByTimezone.mockReturnValue('+351');
    ct.getCountryForTimezone.mockReturnValue({ id: 'PT' });

    expect(getActiveDialCode()).toBe('+351');
    expect(getActiveCountryCode()).toBe('PT');
  });

  it('falls back to Brazil when the time zone has no country (UTC)', () => {
    getPhoneCodeByTimezone.mockReturnValue(undefined);
    ct.getCountryForTimezone.mockReturnValue(null);

    expect(getActiveDialCode()).toBe(FALLBACK_DIAL_CODE);
    expect(getActiveCountryCode()).toBe(FALLBACK_COUNTRY_CODE);
  });
});
