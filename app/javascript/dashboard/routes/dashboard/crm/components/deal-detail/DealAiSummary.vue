<script setup>
import { ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useAccount } from 'dashboard/composables/useAccount';
import CrmDealsAPI from 'dashboard/api/crm/deals';
import Button from 'dashboard/components-next/button/Button.vue';

// On demand only: each summary is a paid call on the company's OpenAI key.
const props = defineProps({
  dealId: { type: [Number, String], required: true },
});

const { t } = useI18n();
const { isAdmin } = useAdmin();
const { accountScopedRoute } = useAccount();

const result = ref(null);
const error = ref('');
const isLoading = ref(false);

const generate = async () => {
  isLoading.value = true;
  error.value = '';
  try {
    const { data } = await CrmDealsAPI.aiSummary(props.dealId);
    result.value = {
      summary: data.payload.summary,
      nextStep: data.payload.next_step,
    };
  } catch (e) {
    error.value =
      e?.response?.data?.error === 'missing_api_key' ? 'NO_KEY' : 'FAILED';
  } finally {
    isLoading.value = false;
  }
};

watch(
  () => props.dealId,
  () => {
    result.value = null;
    error.value = '';
  }
);
</script>

<template>
  <section
    class="flex flex-col gap-2 p-3 border rounded-xl border-n-weak bg-gradient-to-br from-n-iris-2 to-transparent"
  >
    <div class="flex items-center gap-2">
      <span class="i-lucide-sparkles size-4 text-n-iris-11" />
      <h3 class="flex-1 mb-0 text-sm font-medium text-n-slate-12">
        {{ t('CRM.AI_SUMMARY.TITLE') }}
      </h3>
      <Button
        xs
        faded
        slate
        :icon="result ? 'i-lucide-refresh-cw' : 'i-lucide-sparkles'"
        :label="
          result ? t('CRM.AI_SUMMARY.REFRESH') : t('CRM.AI_SUMMARY.GENERATE')
        "
        :is-loading="isLoading"
        @click="generate"
      />
    </div>

    <template v-if="result">
      <p class="mb-0 text-sm text-n-slate-12">{{ result.summary }}</p>
      <p
        v-if="result.nextStep"
        class="flex items-start gap-1.5 mb-0 text-sm text-n-slate-12"
      >
        <span
          class="i-lucide-arrow-right-circle size-4 mt-0.5 text-n-teal-11"
        />
        <span>
          <strong class="font-medium">{{
            t('CRM.AI_SUMMARY.NEXT_STEP')
          }}</strong>
          {{ result.nextStep }}
        </span>
      </p>
      <p class="mb-0 text-xs text-n-slate-10">
        {{ t('CRM.AI_SUMMARY.CHECK') }}
      </p>
    </template>
    <p v-else-if="error === 'NO_KEY'" class="mb-0 text-xs text-n-slate-11">
      {{ t('CRM.AI_SUMMARY.NO_KEY') }}
      <router-link
        v-if="isAdmin"
        :to="accountScopedRoute('settings_applications')"
        class="font-medium text-n-blue-11 hover:underline"
      >
        {{ t('CRM.AI_SUMMARY.CONNECT') }}
      </router-link>
    </p>
    <p v-else-if="error" class="mb-0 text-xs text-n-ruby-11">
      {{ t('CRM.AI_SUMMARY.FAILED') }}
    </p>
    <p v-else class="mb-0 text-xs text-n-slate-11">
      {{ t('CRM.AI_SUMMARY.HINT') }}
    </p>
  </section>
</template>
