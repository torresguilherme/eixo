import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import SidebarPoweredBy from '../SidebarPoweredBy.vue';

withFullI18n('pt_BR');

describe('SidebarPoweredBy', () => {
  it('links to Chatwoot with the localized attribution text', () => {
    const wrapper = mount(SidebarPoweredBy);

    const link = wrapper.find('a');
    expect(link.attributes('href')).toBe('https://www.chatwoot.com');
    expect(link.attributes('target')).toBe('_blank');
    expect(link.attributes('rel')).toBe('noopener noreferrer');
    expect(link.text()).toBe('Baseado no Chatwoot');
  });

  it('hides the attribution when the sidebar is collapsed', () => {
    const wrapper = mount(SidebarPoweredBy, { props: { isCollapsed: true } });

    expect(wrapper.find('a').isVisible()).toBe(false);
  });
});
