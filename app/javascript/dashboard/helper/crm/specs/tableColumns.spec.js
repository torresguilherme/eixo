import { customFieldColumns, normalizeColumns } from '../tableColumns';

describe('CRM table columns', () => {
  const catalog = [
    { key: 'name', label: 'Name' },
    { key: 'email', label: 'Email' },
    ...customFieldColumns([
      { id: 7, attributeKey: 'color', attributeDisplayName: 'Color' },
    ]),
  ];

  it('keeps the primary column first and ignores duplicates and removed fields', () => {
    expect(
      normalizeColumns(
        ['custom:7', 'custom:8', 'email', 'name', 'custom:7'],
        catalog
      )
    ).toEqual(['name', 'custom:7', 'email']);
  });

  it('uses definition IDs for custom columns and preserves their raw keys', () => {
    expect(catalog[2]).toEqual({
      key: 'custom:7',
      label: 'Color',
      attributeKey: 'color',
    });
  });
});
