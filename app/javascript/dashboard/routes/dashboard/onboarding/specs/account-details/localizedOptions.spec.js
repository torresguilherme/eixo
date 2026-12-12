import {
  buildLanguageOptions,
  buildTimezoneOptions,
  timezoneLabel,
} from '../../account-details/localizedOptions';

describe('localizedOptions', () => {
  describe('buildTimezoneOptions', () => {
    it('lists the Brazilian time zones first, starting with São Paulo', () => {
      const options = buildTimezoneOptions('pt-BR');

      expect(options[0].value).toBe('America/Sao_Paulo');
      expect(options.slice(0, 3).map(option => option.value)).toEqual([
        'America/Sao_Paulo',
        'America/Manaus',
        'America/Cuiaba',
      ]);
    });

    it('keeps every other time zone after the Brazilian ones', () => {
      const options = buildTimezoneOptions('pt-BR');
      const values = options.map(option => option.value);

      expect(values).toContain('Europe/Lisbon');
      expect(values.length).toBe(Intl.supportedValuesOf('timeZone').length);
      expect(new Set(values).size).toBe(values.length);
    });
  });

  describe('timezoneLabel', () => {
    it('shows the city, the localized zone name and the offset', () => {
      const label = timezoneLabel('America/Sao_Paulo', 'pt-BR');

      expect(label).toMatch(/^São Paulo · .+ \(GMT-3\)$/);
    });
  });

  describe('buildLanguageOptions', () => {
    it('names the languages in the given locale and sorts them', () => {
      const options = buildLanguageOptions(
        [
          { iso_639_1_code: 'pt_BR', name: 'Portuguese, Brazilian' },
          { iso_639_1_code: 'en', name: 'English' },
          { iso_639_1_code: 'es', name: 'Spanish' },
        ],
        'pt-BR'
      );

      expect(options).toEqual([
        { value: 'es', label: 'Espanhol' },
        { value: 'en', label: 'Inglês' },
        { value: 'pt_BR', label: 'Português (Brasil)' },
      ]);
    });
  });
});
