<script setup>
import { computed, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAlert } from 'dashboard/composables';

// Who sees which deals: everybody sees everything (default) or each agent sees
// their own plus the unassigned ones. Administrators always see everything.
const { t } = useI18n();
const { currentAccount, updateAccount } = useAccount();

const isSaving = ref(false);
const visibility = computed(
  () => currentAccount.value?.settings?.crm_deals_visibility || 'all'
);

const OPTIONS = [
  { value: 'all', icon: 'i-lucide-users', key: 'ALL' },
  { value: 'own', icon: 'i-lucide-user-lock', key: 'OWN' },
];

const choose = async value => {
  if (value === visibility.value || isSaving.value) return;
  isSaving.value = true;
  try {
    await updateAccount({ crm_deals_visibility: value }, { silent: true });
    useAlert(t('CRM.SETTINGS.VISIBILITY.SAVED'));
  } catch {
    useAlert(t('CRM.SETTINGS.VISIBILITY.ERROR'));
  } finally {
    isSaving.value = false;
  }
};
</script>

<template>
  <section class="flex flex-col gap-3">
    <div class="flex flex-col gap-1">
      <h2 class="mb-0 text-base font-medium text-n-slate-12">
        {{ t('CRM.SETTINGS.VISIBILITY.TITLE') }}
      </h2>
      <p class="mb-0 text-sm text-n-slate-11">
        {{ t('CRM.SETTINGS.VISIBILITY.SUBTITLE') }}
      </p>
    </div>
    <div
      class="grid gap-2 sm:grid-cols-2"
      role="radiogroup"
      :aria-label="t('CRM.SETTINGS.VISIBILITY.TITLE')"
    >
      <button
        v-for="option in OPTIONS"
        :key="option.value"
        type="button"
        role="radio"
        :aria-checked="visibility === option.value"
        :disabled="isSaving"
        class="flex items-start gap-3 p-3 text-start transition-colors border border-solid rounded-lg"
        :class="
          visibility === option.value
            ? 'border-n-brand bg-n-brand/5'
            : 'border-n-weak hover:border-n-slate-6'
        "
        @click="choose(option.value)"
      >
        <span
          class="flex items-center justify-center rounded-lg size-8 shrink-0"
          :class="
            visibility === option.value
              ? 'bg-n-brand-solid text-white'
              : 'bg-n-alpha-2 text-n-slate-11'
          "
        >
          <span :class="option.icon" class="size-4" />
        </span>
        <span class="flex flex-col gap-0.5">
          <span class="text-sm font-medium text-n-slate-12">
            {{ t(`CRM.SETTINGS.VISIBILITY.${option.key}`) }}
          </span>
          <span class="text-xs text-n-slate-11">
            {{ t(`CRM.SETTINGS.VISIBILITY.${option.key}_HINT`) }}
          </span>
        </span>
      </button>
    </div>
  </section>
</template>
