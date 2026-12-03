---
name: UI/UX Review
description: Review the EIXOOT (Chatwoot fork) dashboard UI/UX across modules and confirm the design and localization are functional. Use for design audits, visual/UX checks, per-module walkthroughs, and browser testing via the Playwright or computer MCP.
---

# UI/UX Review

Use this skill when asked to check whether the design of the dashboard is
functional, to audit UI/UX module by module, or to walk the app end-to-end in a
browser.

## Preconditions

- The EIXOOT test stack is served at `http://localhost:3100` (isolated test
  instance; the production stack is left untouched).
- Log in with the E2E test account documented in `eixoot-e2e-evidence/`. Do not
  hardcode credentials in reports or skill files.
- The dashboard language follows the account locale. Confirm the account is in
  the expected language before judging translations.

## Workflow

1. Open the app with the Playwright MCP (`browser_navigate`), then take a
   snapshot to read the real DOM instead of guessing from pixels.
2. Log in, then visit each module: Conversations, CRM, Catalog, Tracking,
   Proposals, Pix, Finance, Calendar, Consultations.
3. For every module, verify:
   - It renders: no blank screen, no console error, no broken layout.
   - Labels, buttons, empty states, dialogs and validation messages are in the
     account language — no mixed Portuguese/English.
   - Lists, filters, forms and empty states match the design system (spacing,
     alignment, truncation, responsive width).
4. Capture evidence with `browser_take_screenshot` and read
   `browser_console_messages` for runtime errors.

## Localization check

- Dashboard locale resolution: `uiSettings.locale || account.locale ||
  window.chatwootConfig.selectedLocale`.
- Source strings live in `app/javascript/dashboard/i18n/locale/en/*.json`;
  translations in `.../<locale>/*.json`. A locale file missing entirely makes
  every key fall back to English.
- Backend API messages are localized per account through
  `switch_locale_using_account_locale`; keep `config/locales/<locale>.yml` in
  sync for fork-specific `errors.*` keys.

## Reporting

Separate real defects (broken render, untranslated visible string, mixed
language, overlapping or truncated text) from cosmetic nits. For each finding
cite the module, the screenshot, and the console output.

See `references/checklist.md` for the per-module checklist.
