import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import CalculationList from '../CalculationList.vue';

withFullI18n();

const line = {
  item: 'kit louça',
  quantity: '60.0',
  times: '1.0',
  price: '7.0',
  adjust: [{ kind: 'off', percent: '5.0' }],
  total: '399.0',
  source: 'Kit prices',
};

const text = props =>
  mount(CalculationList, { props }).text().replace(/ /g, ' ');

describe('CalculationList', () => {
  it('shows each value with its discount and the source it was read from', () => {
    const shown = text({
      calculations: [{ status: 'calculated', total: '399.0', lines: [line] }],
    });
    expect(shown).toContain('kit louça: 60 × R$');
    expect(shown).toContain('5% off');
    expect(shown).toContain('price from Kit prices');
    expect(shown).toMatch(/Total: R\$\s?399/);
  });

  it('never shows a subtotal as the total, and says what is still open', () => {
    const shown = text({
      calculations: [
        {
          status: 'calculated',
          total: '399.0',
          complete: false,
          pending: ['Delivery to Delta: R$ 30'],
          recovered: true,
          corrected: true,
          lines: [{ ...line, added: true }],
        },
      ],
    });
    expect(shown).toMatch(/Checked subtotal: R\$\s?399/);
    expect(shown).not.toContain('Total: ');
    expect(shown).toContain('May still change: Delivery to Delta: R$ 30');
    expect(shown).toContain('included by EIXO');
    expect(shown).toContain('EIXO redid it');
    expect(shown).toContain('EIXO used the right one');
  });

  it('says why there is no total', () => {
    expect(
      text({
        calculations: [{ status: 'missing', missing: ['city'], lines: [line] }],
      })
    ).toContain('still to know: city');
    expect(
      text({ calculations: [{ status: 'refused', missing: [], lines: [] }] })
    ).toContain('not for this request');
  });

  it('lists what was looked up, and shows nothing without calculations', () => {
    expect(
      text({ lookups: [{ tool: 'product', query: 'cup', found: [] }] })
    ).toContain('cup: nothing found');
    expect(text({})).toBe('');
  });
});
