import { localeDisplayName } from '../localeDisplayName';

describe('localeDisplayName', () => {
  it('names the locale in the interface language', () => {
    expect(localeDisplayName('pt_BR', 'pt_BR')).toBe('Português (Brasil)');
    expect(localeDisplayName('en', 'pt_BR')).toBe('Inglês');
  });

  it('keeps English names for an English interface', () => {
    expect(localeDisplayName('pt_BR', 'en')).toBe('Brazilian Portuguese');
  });

  it('falls back to the static list or the code itself', () => {
    expect(localeDisplayName('not a locale', 'pt_BR')).toBe('not a locale');
  });
});
