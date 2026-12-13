import { getPhoneCodeByTimezone } from 'timezone-phone-codes';
import ct from 'countries-and-timezones';

const getTimezone = () => Intl.DateTimeFormat().resolvedOptions().timeZone;

// EIXO serves Brazilian businesses: when the browser's time zone doesn't point
// to a country (UTC, for instance), start the phone field on Brazil.
export const FALLBACK_DIAL_CODE = '+55';
export const FALLBACK_COUNTRY_CODE = 'BR';

export const getActiveDialCode = () => {
  return getPhoneCodeByTimezone(getTimezone()) || FALLBACK_DIAL_CODE;
};

export const getActiveCountryCode = () => {
  const country = ct.getCountryForTimezone(getTimezone()) || {};
  return country.id || FALLBACK_COUNTRY_CODE;
};
