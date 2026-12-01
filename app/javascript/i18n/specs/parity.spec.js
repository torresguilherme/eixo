/**
 * Locale parity harness for the pt-BR localization effort (Etapa 0).
 *
 * Compares the target locale (pt_BR) against the base locale (en) for every
 * frontend bundle (dashboard, widget, survey) and surfaces:
 *   - missing keys             (present in en, absent in pt_BR)
 *   - orphan keys              (present in pt_BR, absent in en)
 *   - placeholder mismatches   ({name} interpolation sets differ)
 *   - pluralization mismatches (`|` plural form count differs)
 *
 * Missing keys are asserted strictly: this spec is expected to stay red until
 * the translation steps (Etapas 1-4) land. Orphans and placeholder/pluralization
 * mismatches are compared against the accepted baselines below, which document
 * known pre-existing issues kept on purpose. Anything outside a baseline fails.
 */
import dashboard from '../../dashboard/i18n';
import survey from '../../survey/i18n';
import widget from '../../widget/i18n';

const BASE_LOCALE = 'en';
const TARGET_LOCALE = 'pt_BR';

const bundles = { dashboard, survey, widget };

// pt_BR-only keys kept by decision (removed from `en` and unused by the code).
const ACCEPTED_ORPHANS = {
  dashboard: [
    'CAPTAIN.COPILOT.MORE_PROMPTS',
    'INBOX_MGMT.ADD.WHATSAPP.EMBEDDED_SIGNUP.ACCESS_REQUEST.BUTTON',
    'INBOX_MGMT.ADD.WHATSAPP.EMBEDDED_SIGNUP.ACCESS_REQUEST.DESCRIPTION',
    'INBOX_MGMT.ADD.WHATSAPP.EMBEDDED_SIGNUP.ACCESS_REQUEST.ERROR',
    'INBOX_MGMT.ADD.WHATSAPP.EMBEDDED_SIGNUP.ACCESS_REQUEST.FORM_DESCRIPTION',
    'INBOX_MGMT.ADD.WHATSAPP.EMBEDDED_SIGNUP.ACCESS_REQUEST.SUBMIT',
    'INBOX_MGMT.ADD.WHATSAPP.EMBEDDED_SIGNUP.ACCESS_REQUEST.TITLE',
    'INBOX_MGMT.ADD.WHATSAPP.EMBEDDED_SIGNUP.ACCESS_REQUEST.USE_CASE_LABEL',
    'INBOX_MGMT.ADD.WHATSAPP.EMBEDDED_SIGNUP.ACCESS_REQUEST.USE_CASE_PLACEHOLDER',
    'INBOX_MGMT.CALL_SETTINGS.CALLING.META_HELP',
    'INBOX_MGMT.CALL_SETTINGS.CALLING.META_ON',
    'INBOX_MGMT.CALL_SETTINGS.CALLING.TURN_OFF',
    'INBOX_MGMT.CALL_SETTINGS.CALLING.WHATSAPP_ENABLE',
    'INBOX_MGMT.CALL_SETTINGS.CALLING.WHATSAPP_ENABLE_HELP',
    'INTEGRATION_SETTINGS.SHOPIFY.HELP_TEXT.BODY',
    'INTEGRATION_SETTINGS.SHOPIFY.HELP_TEXT.TITLE',
  ],
  widget: [],
  survey: [],
};

// Pre-existing pt_BR placeholder issues, out of scope for the translation steps.
const ACCEPTED_PLACEHOLDER_MISMATCHES = {
  dashboard: [
    'CAMPAIGN.WHATSAPP.ANALYTICS.PAGE_INFO',
    'CONTACTS_LAYOUT.PAGINATION_FOOTER.SHOWING',
    'PAGINATION_FOOTER.CURRENT_PAGE_INFO',
    'PAGINATION_FOOTER.SHOWING',
  ],
  widget: [],
  survey: [],
};

// Pre-existing pt_BR pluralization issues, out of scope for the translation steps.
const ACCEPTED_PLURAL_MISMATCHES = {
  dashboard: [
    'CAMPAIGN.WHATSAPP.ANALYTICS.PAGE_INFO',
    'CONTACTS_LAYOUT.PAGINATION_FOOTER.SHOWING',
    'HELP_CENTER.ARTICLES_PAGE.ARTICLE_CARD.CARD.VIEWS',
    'PAGINATION_FOOTER.CURRENT_PAGE_INFO',
    'PAGINATION_FOOTER.SHOWING',
  ],
  widget: [],
  survey: [],
};

const isPlainObject = value =>
  value !== null && typeof value === 'object' && !Array.isArray(value);

const flatten = (node, prefix = '', out = {}) => {
  Object.entries(node).forEach(([key, value]) => {
    const path = prefix ? `${prefix}.${key}` : key;
    if (isPlainObject(value)) flatten(value, path, out);
    else out[path] = value;
  });
  return out;
};

const placeholders = value =>
  [...String(value).matchAll(/\{([A-Za-z0-9_]+)\}/g)].map(m => m[1]).sort();

const pluralForms = value =>
  typeof value === 'string' ? value.split('|').length : 1;

const sorted = list => [...list].sort();

describe('pt-BR locale parity', () => {
  describe.each(Object.entries(bundles))('%s', (name, messages) => {
    const base = flatten(messages[BASE_LOCALE] ?? {});
    const target = flatten(messages[TARGET_LOCALE] ?? {});

    it(`bundles the ${TARGET_LOCALE} locale`, () => {
      expect(messages[TARGET_LOCALE]).toBeTruthy();
    });

    it('translates every key present in the base locale', () => {
      const missing = Object.keys(base)
        .filter(key => !(key in target))
        .sort();
      expect(
        missing,
        `${name}: ${missing.length} key(s) missing in ${TARGET_LOCALE}`
      ).toEqual([]);
    });

    it('has no orphan keys outside the accepted baseline', () => {
      const orphans = Object.keys(target)
        .filter(key => !(key in base))
        .sort();
      expect(orphans).toEqual(sorted(ACCEPTED_ORPHANS[name]));
    });

    it('keeps placeholders in sync with the base locale', () => {
      const mismatches = Object.keys(base)
        .filter(key => key in target)
        .filter(
          key =>
            placeholders(base[key]).join('|') !==
            placeholders(target[key]).join('|')
        )
        .sort();
      expect(mismatches).toEqual(sorted(ACCEPTED_PLACEHOLDER_MISMATCHES[name]));
    });

    it('keeps plural forms in sync with the base locale', () => {
      const mismatches = Object.keys(base)
        .filter(key => key in target)
        .filter(key => pluralForms(base[key]) !== pluralForms(target[key]))
        .sort();
      expect(mismatches).toEqual(sorted(ACCEPTED_PLURAL_MISMATCHES[name]));
    });
  });
});
