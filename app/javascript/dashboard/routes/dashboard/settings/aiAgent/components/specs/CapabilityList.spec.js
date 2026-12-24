import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import CapabilityList from '../CapabilityList.vue';

withFullI18n();

const show = capabilities =>
  mount(CapabilityList, { props: { agent: { name: 'Lia', capabilities } } });

describe('CapabilityList', () => {
  it('lists what the server says, each under its own heading', () => {
    const [can, off, cannot] = show({
      can: ['answer', 'catalog'],
      off: ['send'],
      cannot: ['confirm_payments'],
    }).findAll('section');
    expect(can.text()).toContain('Look up prices and stock');
    expect(off.text()).toContain("without the team's approval");
    expect(cannot.text()).toContain('Never does');
    expect(cannot.text()).toContain('Confirm payments');
  });

  it('shows nothing when the server says nothing', () => {
    expect(show(undefined).text()).toBe('');
    expect(show({ can: [], off: [], cannot: ['refund'] }).text()).not.toContain(
      'Off right now'
    );
  });
});
