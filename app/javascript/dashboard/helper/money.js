// Money handling for inputs, without floating point. A value travels as a whole number of
// minor units (cents) while it is edited and as a canonical decimal string ("1500.50") to
// and from the API, so 1.500,00 can never turn into 1,50 or 15,00 on the way. Formatting
// follows the person's locale and the record's currency, never a fixed BRL format.

const DEFAULT_LOCALE = 'pt-BR';

// The number of decimal places a currency uses (BRL 2, JPY 0, KWD 3).
export const fractionDigitsFor = (currency, locale = DEFAULT_LOCALE) => {
  try {
    return new Intl.NumberFormat(locale, {
      style: 'currency',
      currency,
    }).resolvedOptions().maximumFractionDigits;
  } catch {
    return 2;
  }
};

// The decimal and grouping characters of a locale ("," and "." for pt-BR).
export const separatorsFor = (locale = DEFAULT_LOCALE) => {
  const parts = new Intl.NumberFormat(locale).formatToParts(12345.6);
  return {
    decimal: parts.find(part => part.type === 'decimal')?.value || '.',
    group: parts.find(part => part.type === 'group')?.value || ',',
  };
};

const pow10 = digits => 10 ** digits;

// Minor units from an API value: a decimal string ("1500.5", "1500.50") or a number. The
// string is split on its dot so no float arithmetic touches it.
export const toMinorUnits = (value, fractionDigits = 2) => {
  if (value === null || value === undefined || value === '') return null;
  const text =
    typeof value === 'number'
      ? value.toFixed(fractionDigits)
      : String(value).trim();
  const match = text.match(/^(-?)(\d*)(?:\.(\d*))?$/);
  if (!match) return null;
  const [, sign, whole = '', fraction = ''] = match;
  const padded = `${fraction}${'0'.repeat(fractionDigits)}`.slice(
    0,
    fractionDigits
  );
  const minor = Number(`${whole || '0'}${padded}`);
  if (!Number.isSafeInteger(minor)) return null;
  return sign && minor ? -minor : minor;
};

// The canonical decimal string the API stores ("1500.50"), or '' for an empty value.
export const toDecimalString = (minor, fractionDigits = 2) => {
  if (minor === null || minor === undefined) return '';
  const negative = minor < 0;
  const digits = String(Math.abs(minor)).padStart(fractionDigits + 1, '0');
  const whole = digits.slice(0, digits.length - fractionDigits);
  const fraction = digits.slice(digits.length - fractionDigits);
  return `${negative ? '-' : ''}${whole}${fractionDigits ? `.${fraction}` : ''}`;
};

// Reads a pasted or typed amount as people write it, in any common shape:
//   "1500" → 1500,00   "1500,5" → 1500,50   "1.500,50" → 1500,50   "1,500.50" → 1500,50
//   "R$ 1.500,00" → 1500,00   "1.500" → 1500,00 in pt-BR (dot groups) and 1,50 in en-US.
// The last separator followed by one or two digits (up to the currency's decimals) is the
// decimal point; any other separator groups thousands. A lone separator followed by exactly
// three digits is read with the locale's own convention. Returns minor units or null.
export const parseMoneyText = (
  text,
  { locale = DEFAULT_LOCALE, fractionDigits = 2 } = {}
) => {
  const raw = String(text ?? '').trim();
  if (!raw) return null;
  const negative = /^-|^\(.*\)$|-\s*$/.test(
    raw.replace(/[^\d,.\-()]/g, '').trim()
  );
  const cleaned = raw.replace(/[^\d.,]/g, '');
  if (!/\d/.test(cleaned)) return null;

  const separators = [...cleaned.matchAll(/[.,]/g)];
  let whole = cleaned;
  let fraction = '';
  if (separators.length) {
    const last = separators[separators.length - 1];
    const after = cleaned.slice(last.index + 1);
    const sameKindCount = separators.filter(sep => sep[0] === last[0]).length;
    const { decimal } = separatorsFor(locale);
    const isDecimal =
      fractionDigits > 0 &&
      after.length > 0 &&
      after.length <= fractionDigits &&
      // "1.500.000" repeats the grouping character; a decimal point appears once.
      sameKindCount === 1;
    const ambiguousThousands =
      fractionDigits > 0 && after.length === 3 && separators.length === 1;
    // "1.500" means 1500 where the dot groups (pt-BR) and 1,50 where it is the decimal
    // point (en-US), so a lone three-digit tail follows the locale.
    if (isDecimal || (ambiguousThousands && last[0] === decimal)) {
      whole = cleaned.slice(0, last.index);
      fraction = after;
    }
  }
  whole = whole.replace(/[.,]/g, '');
  const minor = toMinorUnits(`${whole || '0'}.${fraction}`, fractionDigits);
  if (minor === null) return null;
  return negative && minor ? -minor : minor;
};

// "R$ 1.500,50" for the locale and currency; the amount comes in minor units.
export const formatMinorUnits = (
  minor,
  { locale = DEFAULT_LOCALE, currency = 'BRL', fractionDigits = 2 } = {}
) => {
  if (minor === null || minor === undefined) return '';
  const value = minor / pow10(fractionDigits);
  try {
    return new Intl.NumberFormat(locale, {
      style: 'currency',
      currency,
      minimumFractionDigits: fractionDigits,
      maximumFractionDigits: fractionDigits,
    }).format(value);
  } catch {
    return toDecimalString(minor, fractionDigits);
  }
};

// The value a form sends to the API: the exact decimal string ("1500.50"), or the fallback
// for an empty field. Numbers from older code paths are accepted and normalised.
export const toMoneyParam = (
  value,
  { fractionDigits = 2, fallback = '0' } = {}
) => {
  const minor = toMinorUnits(value, fractionDigits);
  return minor === null ? fallback : toDecimalString(minor, fractionDigits);
};

// A rate with many decimals (price per million tokens), as the API stores it ("0.028").
// Returns null when the text could mean two different amounts: "1.500" and "1.500,00" are
// refused instead of guessed; "0,028" can only be a decimal.
export const parseRate = text => {
  const raw = String(text ?? '').trim();
  if (!/^\d{1,9}(?:[.,]\d{1,6})?$/.test(raw)) return null;
  return /^[1-9]\d{0,2}[.,]\d{3}$/.test(raw) ? null : raw.replace(',', '.');
};
