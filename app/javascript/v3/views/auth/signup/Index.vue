<script setup>
import { computed } from 'vue';
import SignupForm from './components/Signup/Form.vue';
import HostedDemoSignupForm from './components/Signup/HostedDemoSignupForm.vue';
import AuthLayout from '../../../components/Layout/AuthLayout.vue';
import { useBranding } from 'shared/composables/useBranding';

const props = defineProps({
  shopifyPendingInstall: {
    type: String,
    default: '',
  },
});

const { replaceInstallationName } = useBranding();

const isShopifySignup = computed(() => Boolean(props.shopifyPendingInstall));
const isHostedDemoSignup = computed(
  () =>
    !isShopifySignup.value &&
    window.chatwootConfig?.hostedDemoSignupEnabled === true
);
const loginRoute = computed(() => {
  const route = { name: 'login' };
  if (!isShopifySignup.value) return route;

  const redirectUrl = `settings/integrations/shopify?shopify_pending_install=${props.shopifyPendingInstall}`;
  return { ...route, query: { redirect_url: redirectUrl } };
});
</script>

<template>
  <AuthLayout
    :title="
      isShopifySignup
        ? replaceInstallationName($t('REGISTER.SHOPIFY.TITLE'))
        : isHostedDemoSignup
          ? $t('HOSTED_DEMO.SIGNUP.TITLE')
          : $t('REGISTER.TRY_WOOT')
    "
    :description="
      isShopifySignup
        ? replaceInstallationName($t('REGISTER.SHOPIFY.DESCRIPTION'))
        : isHostedDemoSignup
          ? $t('HOSTED_DEMO.SIGNUP.DESCRIPTION')
          : ''
    "
  >
    <HostedDemoSignupForm v-if="isHostedDemoSignup" />
    <SignupForm v-else :shopify-pending-install="shopifyPendingInstall" />
    <p class="mt-5 mb-0 text-sm text-n-slate-11">
      {{ $t('REGISTER.HAVE_AN_ACCOUNT') }}
      <router-link class="inline-block py-1 text-link" :to="loginRoute">
        {{ $t('LOGIN.SUBMIT') }}
      </router-link>
    </p>
  </AuthLayout>
</template>
