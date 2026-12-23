// The language of the interface, not of the browser, decides how numbers and dates read:
// the i18n setup keeps <html lang> in step with it. `undefined` lets Intl use its default.
export const interfaceLocale = () => {
  const { lang } = document.documentElement;
  try {
    return lang ? Intl.getCanonicalLocales(lang)[0] : undefined;
  } catch {
    return undefined;
  }
};

// 12.5 → "12,5%" in Portuguese. The value is already a percentage, with at most one decimal.
export const formatPercent = value =>
  value === null || value === undefined || Number.isNaN(Number(value))
    ? '—'
    : new Intl.NumberFormat(interfaceLocale(), {
        style: 'percent',
        maximumFractionDigits: 1,
      }).format(Number(value) / 100);
