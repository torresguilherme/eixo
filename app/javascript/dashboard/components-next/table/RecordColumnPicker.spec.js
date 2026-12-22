import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import RecordColumnPicker from './RecordColumnPicker.vue';

withFullI18n();

it('keeps move and restore controls from submitting the column editor', async () => {
  const wrapper = mount(RecordColumnPicker, {
    props: {
      catalog: [
        { key: 'name', label: 'Name' },
        { key: 'email', label: 'Email' },
        { key: 'city', label: 'City' },
      ],
      columns: ['name', 'email', 'city'],
      defaults: ['name', 'email'],
    },
    global: {
      stubs: {
        Dialog: {
          methods: { open() {}, close() {} },
          template:
            '<form @submit.prevent="$emit(\'confirm\')"><slot /></form>',
        },
      },
    },
  });

  await wrapper
    .findAll('button')
    .find(button => button.text() === 'Columns')
    .trigger('click');
  expect(wrapper.get('[aria-label="Move City up"]').attributes('type')).toBe(
    'button'
  );
  const restore = wrapper
    .findAll('button')
    .find(button => button.text() === 'Restore default columns');
  expect(restore.attributes('type')).toBe('button');
  await restore.trigger('click');
  expect(wrapper.emitted('save')).toBeUndefined();
  await wrapper.get('form').trigger('submit');
  expect(wrapper.emitted('save')).toEqual([[['name', 'email']]]);
  wrapper.unmount();
});
