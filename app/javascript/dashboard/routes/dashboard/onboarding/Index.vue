<script setup>
import { ref, computed, onMounted } from 'vue';
import { useVuelidate } from '@vuelidate/core';
import { requiredIf } from '@vuelidate/validators';
import { useI18n } from 'vue-i18n';
import { useRouter } from 'vue-router';
import { useAlert, useTrack } from 'dashboard/composables';
import { ONBOARDING_EVENTS } from 'dashboard/helper/AnalyticsHelper/events';
import { useAccount } from 'dashboard/composables/useAccount';
import { useConfig } from 'dashboard/composables/useConfig';
import { useStore, useMapGetter } from 'dashboard/composables/store';
import Avatar from 'dashboard/components-next/avatar/Avatar.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';
import ComboBox from 'dashboard/components-next/combobox/ComboBox.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import OnboardingBrandPanel from './shared/OnboardingBrandPanel.vue';
import OnboardingField from './account-details/OnboardingField.vue';
import { useAccountEnrichment } from './account-details/useAccountEnrichment';
import {
  buildLanguageOptions,
  buildTimezoneOptions,
} from './account-details/localizedOptions';
import {
  COMPANY_SIZE_OPTIONS,
  INDUSTRY_OPTIONS,
  REFERRAL_SOURCE_OPTIONS,
  USER_ROLE_OPTIONS,
} from './shared/constants';

const { t, locale: uiLocale } = useI18n();
const router = useRouter();
const store = useStore();
const { accountId, currentAccount, finishOnboarding } = useAccount();

// Where each onboarding cursor routes. The backend owns which steps run where;
// the frontend just follows the cursor it advanced us to (no deployment checks).
const STEP_ROUTES = { inbox_setup: 'onboarding_inbox_setup' };
const { enabledLanguages } = useConfig();
const currentUser = useMapGetter('getCurrentUser');
// Self-hosted installs don't get the cloud inbox-setup step, so we hand them to
// the guided setup checklist the first time instead of the bare dashboard.
const isOnChatwootCloud = useMapGetter('globalConfig/isOnChatwootCloud');

const userRole = ref('');
const website = ref('');
const locale = ref('');
const timezone = ref('');
const companySize = ref('');
const industry = ref('');
const referralSource = ref('');
const isSubmitting = ref(false);
const showErrorOnFields = ref(false);

const validationRules = {
  userRole: {},
  // On Chatwoot Cloud the website is required: the onboarding web-widget inbox
  // can't be created without a URL (Channel::WebWidget validates presence).
  // Self-hosted EIXO creates no inbox here, and many small businesses only
  // have WhatsApp or Instagram, so the website stays optional.
  website: { required: requiredIf(() => isOnChatwootCloud.value) },
  locale: {},
  timezone: {},
  companySize: {},
  industry: {},
  referralSource: {},
};

const v$ = useVuelidate(validationRules, {
  userRole,
  website,
  locale,
  timezone,
  companySize,
  industry,
  referralSource,
});

const userName = computed(() => currentUser.value?.name || '');
const userEmail = computed(() => currentUser.value?.email || '');
const accountName = computed(() => currentAccount.value?.name || '');
const { isEnriching, getChangedFields } = useAccountEnrichment({
  locale,
  website,
  timezone,
  companySize,
  industry,
  referralSource,
});

const companyLogo = computed(() => {
  const logos = currentAccount.value?.custom_attributes?.brand_info?.logos;
  if (!logos?.length) return '';
  const square = logos.find(l => l.resolution?.aspect_ratio === 1);
  return (square || logos[0])?.url || '';
});

// Intl wants BCP 47 tags (pt-BR); the app locale uses an underscore (pt_BR).
const intlLocale = computed(() => uiLocale.value.replace('_', '-'));

const translateOptions = options =>
  options.map(option => ({ value: option.value, label: t(option.labelKey) }));

const roleOptions = computed(() => translateOptions(USER_ROLE_OPTIONS));
const industryOptions = computed(() => translateOptions(INDUSTRY_OPTIONS));
const companySizeOptions = computed(() =>
  translateOptions(COMPANY_SIZE_OPTIONS)
);
const referralOptions = computed(() =>
  translateOptions(REFERRAL_SOURCE_OPTIONS)
);
const languageOptions = computed(() =>
  buildLanguageOptions(enabledLanguages || [], intlLocale.value)
);
const timezoneOptions = computed(() => buildTimezoneOptions(intlLocale.value));

const fieldError = field => showErrorOnFields.value && v$.value[field].$error;

onMounted(() => {
  useTrack(ONBOARDING_EVENTS.ACCOUNT_DETAILS_VISITED);
});

const normalizeWebsiteUrl = raw => {
  const trimmed = (raw || '').trim();
  if (!trimmed) return '';
  return /^https?:\/\//i.test(trimmed) ? trimmed : `https://${trimmed}`;
};

const handleSubmit = async () => {
  // Block submit while enrichment is still running so users can't bypass
  // the form with empty values — the controller would otherwise clear
  // onboarding_step and persist incomplete data. Also guard against
  // re-entry while a submit is in flight (double-click/Enter), which would
  // fire parallel requests that can duplicate the auto-created inbox/portal.
  if (isEnriching.value || isSubmitting.value) return;

  v$.value.$touch();
  if (v$.value.$invalid) {
    useAlert(t('ONBOARDING_NEXT.VALIDATION_ERROR'));
    showErrorOnFields.value = true;
    setTimeout(() => {
      showErrorOnFields.value = false;
    }, 600);
    return;
  }

  // Capture which enrichable fields the user edited *before* normalizing the
  // website, so an untouched auto-filled domain isn't falsely flagged.
  const fieldsChanged = getChangedFields();

  // Persist with a scheme so downstream consumers (Firecrawl, portal
  // homepage_link) get a fully-qualified URL regardless of what the user typed.
  website.value = normalizeWebsiteUrl(website.value);

  isSubmitting.value = true;
  try {
    await finishOnboarding({
      name: accountName.value,
      locale: locale.value,
      website: website.value,
      industry: industry.value,
      company_size: companySize.value,
      timezone: timezone.value,
      referral_source: referralSource.value,
      user_role: userRole.value,
      onboarding_step: 'account_details',
    });

    useTrack(ONBOARDING_EVENTS.ACCOUNT_DETAILS_COMPLETED, {
      has_enriched_data: Boolean(
        currentAccount.value?.custom_attributes?.brand_info
      ),
      fields_changed: fieldsChanged,
      user_role: userRole.value,
      company_size: companySize.value,
      industry: industry.value,
      referral_source: referralSource.value,
    });

    useAlert(t('ONBOARDING_NEXT.SUCCESS'));
    // Follow the cursor the backend advanced us to. A next step routes there; no
    // next step means onboarding is complete, so refresh the user (so the router
    // guard sees the cleared cursor) and head to the dashboard.
    const nextStep = currentAccount.value?.custom_attributes?.onboarding_step;
    if (STEP_ROUTES[nextStep]) {
      router.push({
        name: STEP_ROUTES[nextStep],
        params: { accountId: accountId.value },
      });
    } else {
      await store.dispatch('setUser');
      const target = isOnChatwootCloud.value ? 'home' : 'setup_guide_index';
      router.push({ name: target, params: { accountId: accountId.value } });
    }
  } catch {
    useAlert(t('ONBOARDING_NEXT.ERROR'));
  } finally {
    isSubmitting.value = false;
  }
};
</script>

<template>
  <div
    class="flex flex-1 w-full min-h-0 overflow-y-auto text-body-main bg-n-surface-2"
  >
    <OnboardingBrandPanel :current-step="1" />

    <main class="flex justify-center flex-1 px-4 py-10 sm:px-8 lg:py-14">
      <form class="w-full max-w-2xl" @submit.prevent="handleSubmit">
        <p
          class="mb-2 text-xs font-semibold tracking-wider uppercase text-n-blue-11"
        >
          {{ t('ONBOARDING_NEXT.STEP_INDICATOR', { current: 1, total: 3 }) }}
        </p>
        <h1 class="text-heading-1 text-n-slate-12">
          {{ t('ONBOARDING_NEXT.GREETING', { name: userName }) }}
        </h1>
        <p class="mt-2 text-base text-n-slate-11">
          {{ t('ONBOARDING_NEXT.SUBTITLE') }}
        </p>

        <section
          class="p-6 mt-8 border rounded-2xl border-n-weak bg-n-surface-1"
        >
          <div class="flex items-center gap-3 mb-5">
            <Avatar :name="userName" :size="40" rounded-full />
            <div class="min-w-0">
              <h2 class="text-heading-3 text-n-slate-12">
                {{ t('ONBOARDING_NEXT.YOUR_DETAILS') }}
              </h2>
              <p class="flex items-center gap-1 text-sm text-n-slate-11">
                <span class="truncate">{{ userEmail }}</span>
                <Icon
                  v-tooltip="t('ONBOARDING_NEXT.EMAIL_VERIFIED')"
                  icon="i-lucide-badge-check"
                  class="size-4 shrink-0 text-n-teal-11"
                />
              </p>
            </div>
          </div>
          <OnboardingField :label="t('ONBOARDING_NEXT.FIELDS.YOUR_ROLE')">
            <ComboBox
              v-model="userRole"
              :options="roleOptions"
              :has-error="fieldError('userRole')"
              :placeholder="t('ONBOARDING_NEXT.PLACEHOLDERS.SELECT_ROLE')"
              :search-placeholder="t('ONBOARDING_NEXT.PLACEHOLDERS.SEARCH')"
            />
          </OnboardingField>
        </section>

        <section
          class="p-6 mt-4 border rounded-2xl border-n-weak bg-n-surface-1"
        >
          <div class="flex items-center gap-3 mb-5">
            <span
              class="grid rounded-xl size-10 shrink-0 place-items-center bg-n-alpha-2"
            >
              <img
                v-if="companyLogo"
                :src="companyLogo"
                :alt="accountName"
                class="object-contain size-6"
              />
              <Icon
                v-else
                icon="i-lucide-building-2"
                class="size-5 text-n-slate-11"
              />
            </span>
            <div class="min-w-0">
              <h2 class="text-heading-3 text-n-slate-12">
                {{ t('ONBOARDING_NEXT.COMPANY_DETAILS') }}
              </h2>
              <p class="text-sm truncate text-n-slate-11">
                {{ accountName }}
              </p>
            </div>
          </div>

          <div
            v-if="isEnriching"
            class="flex items-center justify-center gap-3 py-10"
          >
            <Spinner :size="16" class="text-n-blue-10" />
            <span class="text-sm text-n-slate-11">
              {{ t('ONBOARDING_NEXT.SETTING_UP') }}
            </span>
          </div>
          <div v-else class="grid gap-5 sm:grid-cols-2">
            <OnboardingField
              class="sm:col-span-2"
              :label="t('ONBOARDING_NEXT.FIELDS.WEBSITE')"
              :hint="
                isOnChatwootCloud ? '' : t('ONBOARDING_NEXT.HINTS.WEBSITE')
              "
              :optional="!isOnChatwootCloud"
            >
              <Input
                v-model="website"
                :placeholder="t('ONBOARDING_NEXT.PLACEHOLDERS.ENTER_WEBSITE')"
                :message="
                  fieldError('website')
                    ? t('ONBOARDING_NEXT.ERRORS.WEBSITE_REQUIRED')
                    : ''
                "
                :message-type="fieldError('website') ? 'error' : 'info'"
              />
            </OnboardingField>
            <OnboardingField :label="t('ONBOARDING_NEXT.FIELDS.INDUSTRY')">
              <ComboBox
                v-model="industry"
                :options="industryOptions"
                :has-error="fieldError('industry')"
                :placeholder="t('ONBOARDING_NEXT.PLACEHOLDERS.SELECT_INDUSTRY')"
                :search-placeholder="t('ONBOARDING_NEXT.PLACEHOLDERS.SEARCH')"
              />
            </OnboardingField>
            <OnboardingField :label="t('ONBOARDING_NEXT.FIELDS.COMPANY_SIZE')">
              <ComboBox
                v-model="companySize"
                :options="companySizeOptions"
                :has-error="fieldError('companySize')"
                :placeholder="
                  t('ONBOARDING_NEXT.PLACEHOLDERS.SELECT_COMPANY_SIZE')
                "
                :search-placeholder="t('ONBOARDING_NEXT.PLACEHOLDERS.SEARCH')"
              />
            </OnboardingField>
            <OnboardingField :label="t('ONBOARDING_NEXT.FIELDS.LANGUAGE')">
              <ComboBox
                v-model="locale"
                :options="languageOptions"
                :has-error="fieldError('locale')"
                :placeholder="t('ONBOARDING_NEXT.PLACEHOLDERS.SELECT_LANGUAGE')"
                :search-placeholder="t('ONBOARDING_NEXT.PLACEHOLDERS.SEARCH')"
              />
            </OnboardingField>
            <OnboardingField :label="t('ONBOARDING_NEXT.FIELDS.TIMEZONE')">
              <ComboBox
                v-model="timezone"
                :options="timezoneOptions"
                :has-error="fieldError('timezone')"
                :placeholder="t('ONBOARDING_NEXT.PLACEHOLDERS.SELECT_TIMEZONE')"
                :search-placeholder="t('ONBOARDING_NEXT.PLACEHOLDERS.SEARCH')"
              />
            </OnboardingField>
            <OnboardingField
              class="sm:col-span-2"
              :label="t('ONBOARDING_NEXT.FIELDS.REFERRAL_SOURCE')"
              optional
            >
              <ComboBox
                v-model="referralSource"
                :options="referralOptions"
                :has-error="fieldError('referralSource')"
                :placeholder="
                  t('ONBOARDING_NEXT.PLACEHOLDERS.SELECT_REFERRAL_SOURCE')
                "
                :search-placeholder="t('ONBOARDING_NEXT.PLACEHOLDERS.SEARCH')"
                direction="up"
              />
            </OnboardingField>
          </div>
        </section>

        <div
          class="flex flex-col gap-3 mt-6 sm:flex-row sm:items-center sm:justify-between"
        >
          <p class="flex items-center gap-2 text-sm text-n-slate-11">
            <Icon icon="i-lucide-info" class="size-4 shrink-0" />
            {{ t('ONBOARDING_NEXT.CHANGE_LATER') }}
          </p>
          <NextButton
            type="submit"
            blue
            trailing-icon
            icon="i-lucide-arrow-right"
            class="justify-center sm:min-w-[12rem]"
            :is-loading="isSubmitting"
            :disabled="isEnriching"
          >
            {{ t('ONBOARDING_NEXT.CONTINUE') }}
          </NextButton>
        </div>
      </form>
    </main>
  </div>
</template>
