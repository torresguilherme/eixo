import { mount, RouterLinkStub } from '@vue/test-utils';
import { ref } from 'vue';
import { withFullI18n } from 'test-i18n';
import SearchResultDealsList from '../SearchResultDealsList.vue';

vi.mock('dashboard/composables/store.js', () => ({
  useMapGetter: () => ref(7),
}));

withFullI18n();

const deal = {
  id: 61,
  name: 'Cozinha planejada',
  value: 48500,
  currency: 'BRL',
  status: 'open',
  contact: { name: 'Fernanda Albuquerque' },
  pipelineStage: { name: 'Qualificado' },
};

const mountList = props =>
  mount(SearchResultDealsList, {
    props,
    global: { stubs: { RouterLink: RouterLinkStub } },
  });

describe('SearchResultDealsList', () => {
  it('links each deal to its page and shows value, status and stage', () => {
    const wrapper = mountList({ deals: [deal], query: 'cozinha' });
    const link = wrapper.findComponent(RouterLinkStub);

    expect(link.props('to')).toBe('/app/accounts/7/crm/deals/61');
    expect(wrapper.text()).toContain('Cozinha planejada');
    expect(wrapper.text()).toContain('Fernanda Albuquerque · Qualificado');
    expect(wrapper.text()).toContain('Open');
    expect(wrapper.text()).toMatch(/48[.,]500/);
  });

  it('falls back to the company when the deal has no contact', () => {
    const wrapper = mountList({
      deals: [{ ...deal, contact: null, company: { name: 'Aroeira' } }],
    });

    expect(wrapper.text()).toContain('Aroeira · Qualificado');
  });

  it('says nothing matched once the search is done', () => {
    const wrapper = mountList({ deals: [], query: 'zzqq' });

    expect(wrapper.findAll('li')).toHaveLength(0);
    expect(wrapper.text()).toContain("No deals found for query 'zzqq'");
  });
});
