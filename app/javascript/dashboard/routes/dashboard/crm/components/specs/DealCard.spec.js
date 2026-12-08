import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import DealCard from '../DealCard.vue';

withFullI18n();

const buildDeal = overrides => ({
  id: 1,
  name: 'Acme renewal',
  value: 1234.5,
  currency: 'USD',
  status: 'open',
  updatedAt: 1704067200, // 2024-01-01
  contact: { name: 'Ada Lovelace', email: 'ada@example.com' },
  company: { name: 'Acme' },
  assignee: { name: 'Grace Hopper', thumbnail: '' },
  ...overrides,
});

const mountCard = deal => mount(DealCard, { props: { deal } });

describe('DealCard', () => {
  it('renders name, value, relation line and update date', () => {
    const wrapper = mountCard(buildDeal());

    expect(wrapper.text()).toContain('Acme renewal');
    expect(wrapper.text()).toContain('1,234.5');
    expect(wrapper.text()).toContain('Ada Lovelace');
    expect(wrapper.text()).toContain('Acme');
    expect(wrapper.text()).toContain('2024');
  });

  it('marks closed deals as locked', () => {
    expect(mountCard(buildDeal({ status: 'won' })).classes()).toContain(
      'crm-deal-locked'
    );
    expect(mountCard(buildDeal({ status: 'open' })).classes()).not.toContain(
      'crm-deal-locked'
    );
  });

  it('shows the AI score badge when the deal has a score', () => {
    const wrapper = mountCard(
      buildDeal({ aiScore: 82, aiScoreBand: 'hot', aiScoreSummary: 'Close soon.' })
    );

    expect(wrapper.text()).toContain('82');
    expect(wrapper.text()).toContain('Hot');
  });

  it('hides the AI score badge when the deal has no score', () => {
    const wrapper = mountCard(buildDeal({ aiScore: null }));

    expect(wrapper.text()).not.toContain('Hot');
  });

  it('emits the deal on click', async () => {
    const deal = buildDeal();
    const wrapper = mountCard(deal);

    await wrapper.trigger('click');

    expect(wrapper.emitted('click')).toEqual([[deal]]);
  });
});
