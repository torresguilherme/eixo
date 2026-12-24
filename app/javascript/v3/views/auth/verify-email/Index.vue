<script setup>
import { useRouter } from 'vue-router';
import AuthLayout from '../../../components/Layout/AuthLayout.vue';
import ResendConfirmation from '../../../components/Form/ResendConfirmation.vue';

const props = defineProps({
  email: {
    type: String,
    default: '',
  },
  redirectUrl: {
    type: String,
    default: '',
  },
});

const router = useRouter();

if (!props.email) {
  router.push({ name: 'login' });
}
</script>

<template>
  <AuthLayout
    :title="$t('REGISTER.VERIFY_EMAIL.TITLE')"
    :description="$t('REGISTER.VERIFY_EMAIL.DESCRIPTION', { email })"
  >
    <ResendConfirmation
      :email="email"
      :redirect-url="redirectUrl"
      :label="$t('REGISTER.VERIFY_EMAIL.RESEND')"
      :success-message="$t('REGISTER.VERIFY_EMAIL.RESEND_SUCCESS')"
    />
    <p class="mt-6 mb-0 text-sm">
      <router-link :to="{ name: 'login' }" class="inline-block py-1 text-link">
        {{ $t('RESET_PASSWORD.GO_BACK_TO_LOGIN') }}
      </router-link>
    </p>
  </AuthLayout>
</template>
