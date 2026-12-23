import { formatPercent, interfaceLocale } from '../interfaceLocale';
import { formatDealDate, formatDealValue } from '../crm/dealFormatters';

const plain = text => text.replace(/\s/g, ' ');

describe('interfaceLocale', () => {
  afterEach(() => {
    document.documentElement.lang = '';
  });

  it('follows the interface language, whatever the browser speaks', () => {
    document.documentElement.lang = 'pt-BR';
    expect(plain(formatDealValue(1234567.89, 'BRL'))).toBe('R$ 1.234.567,89');
    expect(plain(formatDealValue(0, 'BRL'))).toBe('R$ 0,00');
    expect(plain(formatDealValue(150.5, 'BRL'))).toBe('R$ 150,50');
    expect(formatDealDate('2026-12-15')).toContain('dez');

    document.documentElement.lang = 'en';
    expect(plain(formatDealValue(1500, 'BRL'))).toBe('R$1,500.00');
  });

  it('writes percentages with the decimal mark of the language', () => {
    document.documentElement.lang = 'pt-BR';
    expect(formatPercent(12.5)).toBe('12,5%');
    expect(formatPercent(0)).toBe('0%');
    expect(formatPercent(100 / 3)).toBe('33,3%');
    expect(formatPercent(null)).toBe('—');
  });

  it('ignores a language tag Intl does not know', () => {
    document.documentElement.lang = 'x_y_z!';
    expect(interfaceLocale()).toBeUndefined();
  });
});
