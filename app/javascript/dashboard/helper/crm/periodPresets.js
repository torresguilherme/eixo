// Shortcuts for the overview period, as from/to dates (YYYY-MM-DD, local day).
export const PERIOD_PRESETS = [
  'all',
  'this_month',
  'last_30_days',
  'this_year',
];

const pad = number => String(number).padStart(2, '0');
export const toDateParam = date =>
  `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;

export const presetRange = (preset, today = new Date()) => {
  const year = today.getFullYear();
  const month = today.getMonth();
  switch (preset) {
    case 'this_month':
      return {
        from: toDateParam(new Date(year, month, 1)),
        to: toDateParam(today),
      };
    case 'last_30_days': {
      const start = new Date(year, month, today.getDate() - 29);
      return { from: toDateParam(start), to: toDateParam(today) };
    }
    case 'this_year':
      return {
        from: toDateParam(new Date(year, 0, 1)),
        to: toDateParam(today),
      };
    default:
      return { from: '', to: '' };
  }
};

// The preset a from/to pair corresponds to, or 'custom'.
export const matchPreset = (from, to, today = new Date()) =>
  PERIOD_PRESETS.find(preset => {
    const range = presetRange(preset, today);
    return range.from === (from || '') && range.to === (to || '');
  }) || 'custom';
