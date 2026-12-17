import { mount } from '@vue/test-utils';
import EmptyStateLayout from '../EmptyStateLayout.vue';

const mountLayout = props =>
  mount(EmptyStateLayout, {
    props: { title: 'Nada ainda', subtitle: 'Comece aqui', ...props },
    global: { stubs: { Policy: { template: '<div><slot /></div>' } } },
  });

describe('EmptyStateLayout', () => {
  it('keeps the plain layout when no icon or steps are given', () => {
    const wrapper = mountLayout({ showBackdrop: false });
    expect(wrapper.find('ul').exists()).toBe(false);
    expect(wrapper.find('h2').classes()).toContain('text-xl');
  });

  it('shows the icon and the steps as a short plain list', () => {
    const wrapper = mountLayout({
      showBackdrop: false,
      icon: 'i-lucide-qr-code',
      steps: ['Cadastre a chave', 'Crie a cobrança', 'Envie ao cliente'],
    });
    expect(wrapper.find('.i-lucide-qr-code').exists()).toBe(true);
    const items = wrapper.findAll('ul li');
    expect(items).toHaveLength(3);
    expect(items[1].text()).toBe('Crie a cobrança');
    expect(wrapper.find('ol').exists()).toBe(false);
    expect(wrapper.find('h2').classes()).toContain('text-base');
  });
});
