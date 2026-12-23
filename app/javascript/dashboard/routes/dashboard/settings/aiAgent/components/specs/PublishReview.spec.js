import { shallowMount } from '@vue/test-utils';
import PublishReview from '../PublishReview.vue';

vi.mock('vue-i18n', () => ({
  useI18n: () => ({
    t: key => key,
    te: key => key.startsWith('AI_AGENT.STYLE') || key.includes('RULES.ITEMS'),
  }),
}));

it('shows the label of a choice, never its code, and keeps free text as typed', () => {
  const wrapper = shallowMount(PublishReview, {
    props: {
      noteHidden: true,
      changes: [
        { field: 'settings.tone', before: 'friendly', after: 'formal' },
        { field: 'settings.rules', before: [], after: ['one_question'] },
        { field: 'name', before: 'Jota', after: 'formal' },
      ],
    },
  });

  expect(wrapper.text()).toContain('AI_AGENT.STYLE.TONES.formal.LABEL');
  expect(wrapper.text()).toContain('AI_AGENT.RULES.ITEMS.one_question');
  expect(wrapper.findAll('li')[2].text()).toMatch(/Jota\s*formal$/);
});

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

it('shows that resuming after a closing goes from no to yes', () => {
  const wrapper = shallowMount(PublishReview, {
    props: {
      noteHidden: true,
      changes: [
        { field: 'settings.resume_after_close', before: null, after: true },
      ],
    },
  });

  expect(wrapper.find('li').text()).toMatch(
    /AI_AGENT\.OPERATION\.NO.*AI_AGENT\.OPERATION\.YES/s
  );
});
