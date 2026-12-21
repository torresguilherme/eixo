export const PRIMARY_COLUMN = 'name';
export const MAX_TABLE_COLUMNS = 100;

export const normalizeColumns = (keys, catalog) => {
  const available = new Set(catalog.map(column => column.key));
  const selection = Array.isArray(keys) ? keys : [];
  return [
    ...new Set([
      PRIMARY_COLUMN,
      ...selection.filter(key => available.has(key)),
    ]),
  ].slice(0, MAX_TABLE_COLUMNS);
};

export const customFieldColumns = definitions =>
  definitions.map(definition => ({
    key: `custom:${definition.id}`,
    label: definition.attributeDisplayName,
    attributeKey: definition.attributeKey,
  }));

export const formatFieldValue = value => {
  if (value == null || value === '') return '—';
  if (Array.isArray(value)) return value.length ? value.join(', ') : '—';
  return String(value);
};
