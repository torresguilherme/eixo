import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import DealStatusBadge from '../DealStatusBadge.vue';

withFullI18n();

describe('DealStatusBadge', () => {
  it.each([
    ['open', 'Open', 'bg-n-blue-2'],
    ['won', 'Won', 'bg-n-teal-2'],
    ['lost', 'Lost', 'bg-n-ruby-2'],
  ])('renders the %s status in its own color', (status, label, colorClass) => {
    const wrapper = mount(DealStatusBadge, { props: { status } });

    expect(wrapper.text()).toContain(label);
    expect(wrapper.classes()).toContain(colorClass);
  });

  it('falls back to the open label and slate styling for an unknown status', () => {
    const wrapper = mount(DealStatusBadge, { props: { status: 'unknown' } });

    expect(wrapper.text()).toContain('Open');
    expect(wrapper.classes()).toContain('bg-n-label-color');
  });
});
