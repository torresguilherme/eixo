import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import BasePaywallModal from './BasePaywallModal.vue';

vi.mock('dashboard/composables/useAdmin', () => ({
  useAdmin: () => ({ isAdmin: { value: true } }),
}));

const mountPaywall = (props = {}) =>
  mount(BasePaywallModal, {
    props: {
      featurePrefix: 'SLA',
      i18nKey: 'ENTERPRISE_PAYWALL',
      ...props,
    },
  });

describe('BasePaywallModal', () => {
  describe('on a self-hosted installation', () => {
    it('does not promise a purchase and points to the admin', () => {
      withFullI18n('en');
      const wrapper = mountPaywall({
        isOnChatwootCloud: false,
        isSuperAdmin: false,
      });

      const text = wrapper.text();
      expect(text).toContain('Enterprise feature');
      expect(text).toContain('nothing to purchase');
      expect(text).not.toContain('Upgrade now');
    });

    it('offers the super admin a link instead of an upgrade button', () => {
      withFullI18n('en');
      const wrapper = mountPaywall({
        isOnChatwootCloud: false,
        isSuperAdmin: true,
      });

      const link = wrapper.find('a[href="/super_admin"]');
      expect(link.exists()).toBe(true);
      expect(link.text()).toBe('Open Super Admin');
      expect(wrapper.text()).not.toContain('Upgrade now');
    });

    it('renders the Portuguese copy under pt_BR', () => {
      withFullI18n('pt_BR');
      const wrapper = mountPaywall({
        isOnChatwootCloud: false,
        isSuperAdmin: false,
      });

      expect(wrapper.text()).toContain('Recurso Enterprise');
    });
  });

  describe('on Chatwoot cloud', () => {
    it('keeps the upgrade wording and action for admins', () => {
      withFullI18n('en');
      const wrapper = mountPaywall({
        isOnChatwootCloud: true,
        isSuperAdmin: false,
      });

      expect(wrapper.text()).toContain('Upgrade now');
    });
  });
});
