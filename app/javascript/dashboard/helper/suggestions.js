// Ready-made answers for form fields, kept in the locale files as
// "a|b|c" so each language has its own. Values already in use are left out.
export const suggestionList = (t, key, taken = []) => {
  const used = new Set(taken.map(value => String(value).trim().toLowerCase()));
  return t(key)
    .split('|')
    .map(value => value.trim())
    .filter(value => value && !used.has(value.toLowerCase()));
};
