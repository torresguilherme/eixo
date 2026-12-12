// Brazilian time zones come first: almost every EIXO account is in Brazil, and
// the full IANA list has more than 400 entries.
const BRAZILIAN_CITIES = {
  'America/Sao_Paulo': 'São Paulo',
  'America/Manaus': 'Manaus',
  'America/Cuiaba': 'Cuiabá',
  'America/Fortaleza': 'Fortaleza',
  'America/Recife': 'Recife',
  'America/Bahia': 'Salvador',
  'America/Belem': 'Belém',
  'America/Porto_Velho': 'Porto Velho',
  'America/Rio_Branco': 'Rio Branco',
  'America/Noronha': 'Fernando de Noronha',
};
const PREFERRED_TIMEZONES = Object.keys(BRAZILIAN_CITIES);

const timezoneNameFormat = (locale, timeZone, timeZoneName) => {
  const parts = new Intl.DateTimeFormat(locale, {
    timeZone,
    timeZoneName,
  }).formatToParts(new Date());
  return parts.find(part => part.type === 'timeZoneName')?.value || '';
};

const cityName = timeZone =>
  BRAZILIAN_CITIES[timeZone] || timeZone.split('/').pop().replace(/_/g, ' ');

export const timezoneLabel = (timeZone, locale) => {
  const name = timezoneNameFormat(locale, timeZone, 'longGeneric');
  const offset = timezoneNameFormat(locale, timeZone, 'shortOffset');
  return `${cityName(timeZone)} · ${name} (${offset})`;
};

export const buildTimezoneOptions = locale => {
  const all = Intl.supportedValuesOf('timeZone');
  const preferred = PREFERRED_TIMEZONES.filter(zone => all.includes(zone));
  const others = all.filter(zone => !PREFERRED_TIMEZONES.includes(zone));
  return [...preferred, ...others].map(zone => ({
    value: zone,
    label: timezoneLabel(zone, locale),
  }));
};

const capitalize = text => text.charAt(0).toUpperCase() + text.slice(1);

// Language names come from the browser in the user's own language
// ("Português (Brasil)"), instead of the English names the API sends.
export const buildLanguageOptions = (languages, locale) => {
  const names = new Intl.DisplayNames([locale], { type: 'language' });
  return languages
    .map(language => {
      const code = language.iso_639_1_code;
      const translated = names.of(code.replace('_', '-'));
      return { value: code, label: capitalize(translated || language.name) };
    })
    .sort((a, b) => a.label.localeCompare(b.label, locale));
};
