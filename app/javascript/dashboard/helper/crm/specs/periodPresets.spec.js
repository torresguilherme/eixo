import { presetRange, matchPreset } from '../periodPresets';

const TODAY = new Date(2026, 11, 12);

describe('periodPresets', () => {
  it('builds the ranges from the local day', () => {
    expect(presetRange('this_month', TODAY)).toEqual({
      from: '2026-12-01',
      to: '2026-12-12',
    });
    expect(presetRange('last_30_days', TODAY)).toEqual({
      from: '2026-11-13',
      to: '2026-12-12',
    });
    expect(presetRange('this_year', TODAY)).toEqual({
      from: '2026-01-01',
      to: '2026-12-12',
    });
    expect(presetRange('all', TODAY)).toEqual({ from: '', to: '' });
  });

  it('recognises a preset from its dates', () => {
    expect(matchPreset('2026-12-01', '2026-12-12', TODAY)).toBe('this_month');
    expect(matchPreset('', '', TODAY)).toBe('all');
    expect(matchPreset('2026-10-01', '2026-10-31', TODAY)).toBe('custom');
  });
});
