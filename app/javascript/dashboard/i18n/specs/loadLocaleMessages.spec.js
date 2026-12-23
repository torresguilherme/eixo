import { createI18n } from 'vue-i18n';
import { nextTick } from 'vue';
import messages, { autoLoadLocales, loadLocaleMessages } from 'dashboard/i18n';

const buildI18n = () =>
  createI18n({ legacy: false, locale: 'en', fallbackLocale: 'en', messages });

describe('dashboard i18n loading', () => {
  it('bundles only English and Brazilian Portuguese', () => {
    expect(Object.keys(messages).sort()).toEqual(['en', 'pt_BR']);
  });

  it('fetches a language the first time it is needed', async () => {
    const { global } = buildI18n();
    expect(global.availableLocales).not.toContain('de');

    await loadLocaleMessages(global, 'de');

    expect(global.availableLocales).toContain('de');
    expect(global.getLocaleMessage('de').GENERAL_SETTINGS).toBeDefined();
  });

  it('ignores languages it does not know', async () => {
    const { global } = buildI18n();
    await loadLocaleMessages(global, 'xx');
    expect(global.availableLocales).not.toContain('xx');
  });

  it('loads the messages when the app switches language', async () => {
    const i18n = buildI18n();
    autoLoadLocales(i18n);

    i18n.global.locale.value = 'fr';
    await nextTick();
    await loadLocaleMessages(i18n.global, 'fr');

    expect(i18n.global.availableLocales).toContain('fr');
  });

  it('keeps <html lang> in step with the interface language', async () => {
    const i18n = buildI18n();
    autoLoadLocales(i18n);
    expect(document.documentElement.lang).toBe('en');

    i18n.global.locale.value = 'pt_BR';
    await nextTick();

    expect(document.documentElement.lang).toBe('pt-BR');
  });
});
