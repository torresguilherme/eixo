import {
  formatMinorUnits,
  fractionDigitsFor,
  parseMoneyText,
  parseRate,
  toDecimalString,
  toMinorUnits,
} from '../money';

const br = text => parseMoneyText(text, { locale: 'pt-BR', fractionDigits: 2 });
const us = text => parseMoneyText(text, { locale: 'en-US', fractionDigits: 2 });

describe('money', () => {
  describe('parseMoneyText', () => {
    it.each([
      ['1500', 150000],
      ['1500,5', 150050],
      ['1500,50', 150050],
      ['1.500,50', 150050],
      ['1.500,00', 150000],
      ['1,500.50', 150050],
      ['R$ 1.500,00', 150000],
      ['1.500', 150000],
      ['1.500.000', 150000000],
      ['0,01', 1],
      ['  12  ', 1200],
    ])('reads %s in pt-BR as %i minor units', (text, minor) => {
      expect(br(text)).toBe(minor);
    });

    it('never reads 1.500,00 as 15,00 or 1,50', () => {
      expect(br('1.500,00')).not.toBe(1500);
      expect(br('1.500,00')).not.toBe(150);
    });

    it('follows the locale for a lone three-digit tail', () => {
      expect(us('1.500')).toBe(150);
      expect(us('1,500')).toBe(150000);
      expect(us('$1,500.50')).toBe(150050);
    });

    it('returns null for text without digits', () => {
      expect(br('')).toBeNull();
      expect(br('abc')).toBeNull();
    });

    it('keeps a negative sign', () => {
      expect(br('-1.500,00')).toBe(-150000);
    });

    it('uses the currency decimals', () => {
      expect(
        parseMoneyText('1500', { locale: 'ja-JP', fractionDigits: 0 })
      ).toBe(1500);
    });
  });

  describe('toMinorUnits / toDecimalString', () => {
    it('round-trips API strings without floats', () => {
      expect(toMinorUnits('1500.5')).toBe(150050);
      expect(toMinorUnits('1500.50')).toBe(150050);
      expect(toMinorUnits(0.1 + 0.2)).toBe(30);
      expect(toDecimalString(150050)).toBe('1500.50');
      expect(toDecimalString(1)).toBe('0.01');
      expect(toDecimalString(-5)).toBe('-0.05');
      expect(toDecimalString(null)).toBe('');
      expect(toMinorUnits('')).toBeNull();
    });

    it('handles the largest decimal(14,2) value exactly', () => {
      expect(toDecimalString(toMinorUnits('999999999999.99'))).toBe(
        '999999999999.99'
      );
    });
  });

  describe('formatMinorUnits', () => {
    it('formats with the locale and currency', () => {
      expect(
        formatMinorUnits(123456, { locale: 'pt-BR', currency: 'BRL' })
      ).toMatch(/R\$\s1\.234,56/);
      expect(
        formatMinorUnits(123456, { locale: 'en-US', currency: 'USD' })
      ).toBe('$1,234.56');
      expect(fractionDigitsFor('JPY', 'ja-JP')).toBe(0);
    });
  });

  describe('parseRate', () => {
    it.each([
      ['0,28', '0.28'],
      ['0.028', '0.028'],
      ['1500', '1500'],
      ['0,000125', '0.000125'],
    ])('reads %s', (text, expected) => expect(parseRate(text)).toBe(expected));

    it.each(['1.500', '1,500', '1.500,00', 'abc', '-1', ''])(
      'refuses %s instead of guessing',
      text => expect(parseRate(text)).toBeNull()
    );
  });
});
