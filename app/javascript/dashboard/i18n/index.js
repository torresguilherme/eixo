import { watch } from 'vue';

// One line per dashboard locale enabled in config/initializers/languages.rb.
// A locale enabled there but missing here renders in English until its line is added.
//
// English (the fallback) and Brazilian Portuguese (EIXO's default) ship in the
// main bundle. Every other language is a separate chunk, fetched the first time
// someone switches to it: bundling all of them made the dashboard ~20 MB.
const bundledFiles = import.meta.glob(
  ['./locale/en/*.json', './locale/pt_BR/*.json'],
  { eager: true, import: 'default' }
);

const lazyFiles = import.meta.glob(
  [
    './locale/ar/*.json',
    './locale/bg/*.json',
    './locale/ca/*.json',
    './locale/cs/*.json',
    './locale/da/*.json',
    './locale/de/*.json',
    './locale/el/*.json',
    './locale/es/*.json',
    './locale/et/*.json',
    './locale/fa/*.json',
    './locale/fi/*.json',
    './locale/fr/*.json',
    './locale/he/*.json',
    './locale/hr/*.json',
    './locale/hu/*.json',
    './locale/id/*.json',
    './locale/is/*.json',
    './locale/it/*.json',
    './locale/ja/*.json',
    './locale/ko/*.json',
    './locale/lt/*.json',
    './locale/lv/*.json',
    './locale/ml/*.json',
    './locale/nl/*.json',
    './locale/no/*.json',
    './locale/pl/*.json',
    './locale/pt/*.json',
    './locale/ro/*.json',
    './locale/ru/*.json',
    './locale/sk/*.json',
    './locale/sl/*.json',
    './locale/sr/*.json',
    './locale/sv/*.json',
    './locale/ta/*.json',
    './locale/th/*.json',
    './locale/tr/*.json',
    './locale/uk/*.json',
    './locale/uz/*.json',
    './locale/vi/*.json',
    './locale/zh_CN/*.json',
    './locale/zh_TW/*.json',
  ],
  { import: 'default' }
);

const localeOf = path => path.split('/')[2];

const messages = {};

Object.entries(bundledFiles).forEach(([path, translations]) => {
  const locale = localeOf(path);
  messages[locale] = { ...messages[locale], ...translations };
});

const lazyLoaders = {};
Object.entries(lazyFiles).forEach(([path, load]) => {
  const locale = localeOf(path);
  (lazyLoaders[locale] ||= []).push(load);
});

// Every locale the dashboard can show, bundled or not.
export const LOCALES = [
  ...new Set([...Object.keys(messages), ...Object.keys(lazyLoaders)]),
].sort();

const pending = {};

// Fetches a locale's messages into the i18n instance, once. Until they arrive
// the screen shows the English fallback; unknown locales resolve to nothing.
export const loadLocaleMessages = (i18n, locale) => {
  const loaders = lazyLoaders[locale];
  if (!loaders || i18n.availableLocales.includes(locale)) {
    return Promise.resolve();
  }
  pending[locale] ||= Promise.all(loaders.map(load => load()))
    .then(parts => {
      i18n.setLocaleMessage(locale, Object.assign({}, ...parts));
    })
    .catch(() => {
      delete pending[locale];
    });
  return pending[locale];
};

// Loads the messages of whatever locale the app switches to, and keeps
// <html lang> in step so screen readers use the right voice (pt_BR -> pt-BR).
export const autoLoadLocales = i18n => {
  watch(
    () => i18n.global.locale.value,
    locale => {
      if (locale && typeof document !== 'undefined') {
        document.documentElement.lang = String(locale).replace('_', '-');
      }
      return loadLocaleMessages(i18n.global, locale);
    },
    { immediate: true }
  );
};

export default messages;
