import { config } from '@vue/test-utils';
import { createI18n } from 'vue-i18n';
import FloatingVue from 'floating-vue';

// Specs expect the en-US number and date formats CI produces. Node takes its
// default locale from the operating system, and on Windows LANG/LC_ALL do not
// change it, so a pt-BR machine failed every spec that formats with the
// default locale. Calls that name a locale are left alone.
const TEST_LOCALE = 'en-US';
const withLocale = locales => locales ?? TEST_LOCALE;
[
  'NumberFormat',
  'DateTimeFormat',
  'PluralRules',
  'RelativeTimeFormat',
  'ListFormat',
].forEach(name => {
  const Original = Intl[name];
  // eslint-disable-next-line func-names
  const Pinned = function (locales, options) {
    return new Original(withLocale(locales), options);
  };
  Pinned.prototype = Original.prototype;
  Pinned.supportedLocalesOf = Original.supportedLocalesOf.bind(Original);
  Intl[name] = Pinned;
});
[
  [Number.prototype, 'toLocaleString'],
  [Date.prototype, 'toLocaleString'],
  [Date.prototype, 'toLocaleDateString'],
  [Date.prototype, 'toLocaleTimeString'],
].forEach(([proto, method]) => {
  const original = proto[method];
  // eslint-disable-next-line no-param-reassign, func-names
  proto[method] = function (locales, options) {
    return original.call(this, withLocale(locales), options);
  };
});

// No messages: loading them here would pull 2537 locale files into every spec.
// Specs asserting on translated copy should use withFullI18n from vitest.i18n.
const i18n = createI18n({
  legacy: false,
  locale: 'en',
  messages: {},
  missingWarn: false,
  fallbackWarn: false,
});

config.global.plugins = [i18n, FloatingVue];
config.global.stubs = {
  WootModal: { template: '<div><slot/></div>' },
  WootModalHeader: { template: '<div><slot/></div>' },
  NextButton: { template: '<button><slot/></button>' },
};
