<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { copyTextToClipboard } from 'shared/helpers/clipboard';
import { useAlert } from 'dashboard/composables';
import { useAccount } from 'dashboard/composables/useAccount';
import NextButton from 'next/button/Button.vue';

// A short, ordered walkthrough of the SAML/SSO setup, shown above the raw fields so an
// administrator knows what to copy, where to paste it in their identity provider, and what
// to bring back. It only renders when the SAML login option is available, and warns when
// the login option is still turned off at the installation level.
const props = defineProps({
  spEntityId: {
    type: String,
    default: '',
  },
});

const { t } = useI18n();
const { accountId } = useAccount();

const acsUrl = computed(() => {
  const currentHost = window.location.origin;
  return `${currentHost}/omniauth/saml/callback?account_id=${accountId.value}`;
});

// The login page shows the SSO option only when the installation allows it. If it does not,
// the admin has to flip ENABLE_SAML_SSO_LOGIN in the Super Admin before members can use SSO.
const ssoLoginEnabled = computed(() =>
  (window.chatwootConfig?.allowedLoginMethods || ['email']).includes('saml')
);

const copyableValues = computed(() => [
  {
    key: 'ACS_URL',
    label: t('SECURITY_SETTINGS.SAML.ACS_URL.LABEL'),
    value: acsUrl.value,
  },
  {
    key: 'SP_ENTITY_ID',
    label: t('SECURITY_SETTINGS.SAML.SP_ENTITY_ID.LABEL'),
    value: props.spEntityId,
  },
]);

// The walkthrough in order; the first step also shows the values to copy, so the template
// can render its own copy rows there.
const steps = computed(() => [
  {
    number: 1,
    title: t('SECURITY_SETTINGS.SAML.GUIDE.STEP_COPY.TITLE'),
    hint: t('SECURITY_SETTINGS.SAML.GUIDE.STEP_COPY.HINT'),
    showsValues: true,
  },
  {
    number: 2,
    title: t('SECURITY_SETTINGS.SAML.GUIDE.STEP_IDP.TITLE'),
    hint: t('SECURITY_SETTINGS.SAML.GUIDE.STEP_IDP.HINT'),
    showsValues: false,
  },
  {
    number: 3,
    title: t('SECURITY_SETTINGS.SAML.GUIDE.STEP_PASTE.TITLE'),
    hint: t('SECURITY_SETTINGS.SAML.GUIDE.STEP_PASTE.HINT'),
    showsValues: false,
  },
  {
    number: 4,
    title: t('SECURITY_SETTINGS.SAML.GUIDE.STEP_TEST.TITLE'),
    hint: t('SECURITY_SETTINGS.SAML.GUIDE.STEP_TEST.HINT'),
    showsValues: false,
  },
]);

const handleCopy = async text => {
  await copyTextToClipboard(text);
  useAlert(t('SECURITY_SETTINGS.SAML.COPY_SUCCESS'));
};
</script>

<template>
  <section
    class="rounded-xl border border-n-weak bg-n-solid-1 w-full text-sm text-n-slate-12"
  >
    <div class="px-4 py-3 border-b border-n-weak">
      <h3 class="text-sm font-medium text-n-slate-12">
        {{ t('SECURITY_SETTINGS.SAML.GUIDE.TITLE') }}
      </h3>
      <p class="mt-1 mb-0 text-xs text-n-slate-11">
        {{ t('SECURITY_SETTINGS.SAML.GUIDE.SUBTITLE') }}
      </p>
    </div>

    <div
      v-if="!ssoLoginEnabled"
      class="mx-4 mt-3 rounded-lg bg-n-amber-3 px-3 py-2 text-xs text-n-amber-11"
    >
      {{ t('SECURITY_SETTINGS.SAML.GUIDE.PREREQUISITE_WARNING') }}
    </div>

    <ol class="list-none p-4 space-y-3">
      <li v-for="step in steps" :key="step.number" class="flex gap-3">
        <span
          class="flex items-center justify-center shrink-0 size-6 rounded-full bg-n-alpha-black2 text-xs font-medium text-n-slate-12"
        >
          {{ step.number }}
        </span>
        <div class="flex-1">
          <p class="mb-1 font-medium text-n-slate-12">
            {{ step.title }}
          </p>
          <p class="mb-2 text-xs text-n-slate-11">
            {{ step.hint }}
          </p>
          <template v-if="step.showsValues">
            <div
              v-for="item in copyableValues"
              :key="item.key"
              class="flex items-center justify-between gap-2 rounded-lg border border-n-weak px-3 py-1.5 mb-1"
            >
              <span class="text-n-slate-11 shrink-0">{{ item.label }}</span>
              <span class="flex-1 truncate">{{ item.value }}</span>
              <NextButton
                type="button"
                ghost
                sm
                slate
                icon="i-lucide-copy"
                @click="handleCopy(item.value)"
              />
            </div>
          </template>
        </div>
      </li>
    </ol>
  </section>
</template>
