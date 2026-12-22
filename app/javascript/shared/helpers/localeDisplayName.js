import allLocales from 'shared/constants/locales.js';

const toBcp47 = code => String(code || '').replace('_', '-');

// Names a content locale in the interface language ("Português (Brasil)" for
// a pt-BR interface), falling back to the English list when the browser
// cannot name it.
export const localeDisplayName = (code, uiLocale = 'en') => {
  try {
    const name = new Intl.DisplayNames([toBcp47(uiLocale)], {
      type: 'language',
    }).of(toBcp47(code));
    if (name && name !== toBcp47(code)) {
      return (
        name.charAt(0).toLocaleUpperCase(toBcp47(uiLocale)) + name.slice(1)
      );
    }
  } catch {
    // Invalid or unsupported code: use the static list below.
  }
  return allLocales[code] || code;
};
