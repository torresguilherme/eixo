import { shallowMount } from '@vue/test-utils';
import { usePolicy } from 'dashboard/composables/usePolicy';
import Button from 'dashboard/components-next/button/Button.vue';
import ContactHeader from '../ContactHeader.vue';
import ContactMoreActions from '../components/ContactMoreActions.vue';

vi.mock('dashboard/composables/usePolicy');

const ADD_CONTACT =
  'CONTACTS_LAYOUT.HEADER.ACTIONS.CONTACT_CREATION.ADD_CONTACT';

const mountHeader = (props = {}) =>
  shallowMount(ContactHeader, {
    props: { headerTitle: 'Contacts', buttonLabel: 'Send message', ...props },
    global: {
      mocks: { $t: key => key },
      stubs: {
        ModulePageHeader: {
          template: '<header><slot name="actions" /></header>',
        },
        ModuleToolbar: { template: '<div><slot /></div>' },
      },
    },
  });

describe('ContactHeader', () => {
  it('shows a visible add-contact button that emits add', async () => {
    const wrapper = mountHeader();

    const addButton = wrapper
      .findAllComponents(Button)
      .find(button => button.props('label') === ADD_CONTACT);

    expect(addButton).toBeDefined();
    await addButton.vm.$emit('click');
    expect(wrapper.emitted('add')).toHaveLength(1);
  });

  it('allows a shared segment to be duplicated when it cannot be edited', () => {
    const wrapper = mountHeader({
      isSegmentsView: true,
      canEditSegment: false,
    });

    expect(wrapper.find('[aria-label="CRM.VIEWS.DUPLICATE"]').exists()).toBe(
      true
    );
    expect(wrapper.find('[aria-label="CRM.VIEWS.EDIT"]').exists()).toBe(false);
    expect(wrapper.find('#toggleContactsFilterButton').exists()).toBe(false);
  });
});

describe('ContactMoreActions', () => {
  const mountActions = canManage => {
    usePolicy.mockReturnValue({ checkPermissions: () => canManage });
    return shallowMount(ContactMoreActions, {
      global: {
        mocks: { $t: key => key },
        directives: { onClickaway: {} },
      },
    });
  };

  it('hides the menu when the user can neither import nor export', () => {
    expect(mountActions(false).html()).not.toContain('i-lucide-ellipsis');
  });

  it('keeps the menu for users who manage contacts', () => {
    expect(mountActions(true).findComponent(Button).exists()).toBe(true);
  });
});
