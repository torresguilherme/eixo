import fs from 'fs';
import path from 'path';

// The product speaks Portuguese (pt_BR) by default. The checks read the text from the
// product's own translation files, so they verify that the right text is on the right
// element without repeating it here; TEST_LOCALE=en runs them against an English install.
const LOCALE = process.env.TEST_LOCALE || 'pt_BR';
const LOCALE_DIR = path.resolve(
  __dirname,
  '../../../app/javascript/dashboard/i18n/locale',
  LOCALE
);

export const copy = (file: string, key: string): string => {
  const messages = JSON.parse(
    fs.readFileSync(path.join(LOCALE_DIR, `${file}.json`), 'utf8')
  );
  const text = key
    .split('.')
    .reduce((node, part) => node?.[part], messages as any);
  if (typeof text !== 'string') throw new Error(`No text for ${file}:${key}`);
  return text;
};

// Where a person lands after signing in.
export const HOME_URL = /\/app\/accounts\/\d+\/inicio/;
