import { shallowMount } from '@vue/test-utils';
import PublishReview from '../PublishReview.vue';

vi.mock('vue-i18n', () => ({
  useI18n: () => ({ t: key => key }),
}));

it('shows the actual FAQ text in the changes being reviewed', () => {
  const wrapper = shallowMount(PublishReview, {
    props: {
      noteHidden: true,
      changes: [
        {
          field: 'settings.faq',
          before: [{ question: 'Do you deliver?', answer: 'Pickup only.' }],
          after: [{ question: 'Do you deliver?', answer: 'Within town.' }],
        },
      ],
    },
  });

  expect(wrapper.text()).toContain('Do you deliver?');
  expect(wrapper.text()).toContain('Pickup only.');
  expect(wrapper.text()).toContain('Within town.');
  expect(wrapper.text()).not.toContain('[object Object]');
});
