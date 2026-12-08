<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useCrmNichesStore } from 'dashboard/stores/crm/niches';

import Button from 'dashboard/components-next/button/Button.vue';
import Select from 'dashboard/components-next/select/Select.vue';

const emit = defineEmits(['applied']);

const { t } = useI18n();
const nichesStore = useCrmNichesStore();

const selectedKey = ref('');
const isUnavailable = ref(false);

const niches = computed(() => nichesStore.getNiches);
const currentNiche = computed(() => nichesStore.getCurrentNicheRecord);
const uiFlags = computed(() => nichesStore.getUIFlags);
const isApplying = computed(() => uiFlags.value.applying);
const isVisible = computed(
  () => !isUnavailable.value && niches.value.length > 0
);

const options = computed(() =>
  niches.value.map(niche => ({ value: niche.key, label: niche.label }))
);

const selectedNiche = computed(
  () => niches.value.find(niche => niche.key === selectedKey.value) || null
);

const hasChanged = computed(
  () =>
    Boolean(selectedKey.value) && selectedKey.value !== nichesStore.currentNiche
);

// Chaves estáticas para o lint de i18n: mapeamos as features recomendadas para
// rótulos legíveis e caímos na própria chave quando não há tradução.
const featureLabels = computed(() => ({
  labels: t('CRM_NICHES.FEATURES.labels'),
  canned_responses: t('CRM_NICHES.FEATURES.canned_responses'),
  automations: t('CRM_NICHES.FEATURES.automations'),
  macros: t('CRM_NICHES.FEATURES.macros'),
  campaigns: t('CRM_NICHES.FEATURES.campaigns'),
  sla: t('CRM_NICHES.FEATURES.sla'),
  integrations: t('CRM_NICHES.FEATURES.integrations'),
  companies: t('CRM_NICHES.FEATURES.companies'),
  agent_bots: t('CRM_NICHES.FEATURES.agent_bots'),
  audit_logs: t('CRM_NICHES.FEATURES.audit_logs'),
  custom_roles: t('CRM_NICHES.FEATURES.custom_roles'),
  help_center: t('CRM_NICHES.FEATURES.help_center'),
}));

const featureLabel = feature => featureLabels.value[feature] || feature;

const syncSelection = () => {
  selectedKey.value = nichesStore.currentNiche || '';
};

const load = async () => {
  try {
    await nichesStore.ensureLoaded();
    syncSelection();
  } catch {
    // Instalações sem enterprise não expõem nichos; escondemos a seção.
    isUnavailable.value = true;
  }
};

const applyNiche = async () => {
  if (!hasChanged.value) return;

  try {
    await nichesStore.apply(selectedKey.value);
    useAlert(t('CRM_NICHES.APPLIED'));
    emit('applied');
  } catch {
    useAlert(t('CRM_NICHES.ERROR'));
  }
};

watch(currentNiche, syncSelection);

onMounted(load);
</script>

<template>
  <section
    v-show="isVisible"
    class="p-6 mx-6 mt-6 border rounded-xl border-n-weak bg-n-solid-1"
  >
    <div
      class="flex flex-col gap-4 lg:flex-row lg:items-start lg:justify-between"
    >
      <div class="flex flex-col gap-1 max-w-2xl">
        <h2 class="mb-0 text-base font-medium text-n-slate-12">
          {{ t('CRM_NICHES.TITLE') }}
        </h2>
        <p class="mb-0 text-sm text-n-slate-11">
          {{ t('CRM_NICHES.SUBTITLE') }}
        </p>
        <p class="mt-2 mb-0 text-sm text-n-slate-11">
          <span class="font-medium text-n-slate-12">
            {{ t('CRM_NICHES.CURRENT') }}
          </span>
          {{ currentNiche ? currentNiche.label : t('CRM_NICHES.NONE') }}
        </p>
      </div>

      <div class="flex flex-col gap-3 min-w-[18rem]">
        <Select
          v-model="selectedKey"
          :options="options"
          :placeholder="t('CRM_NICHES.SELECT_PLACEHOLDER')"
          :aria-label="t('CRM_NICHES.LABEL')"
        />
        <Button
          color="blue"
          icon="i-lucide-wand-sparkles"
          :label="t('CRM_NICHES.APPLY')"
          :is-loading="isApplying"
          :disabled="!hasChanged || isApplying"
          @click="applyNiche"
        />
      </div>
    </div>

    <div v-if="selectedNiche" class="flex flex-col gap-2 mt-5">
      <p class="mb-0 text-sm text-n-slate-12">
        {{ selectedNiche.highlight }}
      </p>
      <div class="flex flex-wrap items-center gap-2">
        <span class="text-xs text-n-slate-10">
          {{ t('CRM_NICHES.RECOMMENDED') }}
        </span>
        <span
          v-for="feature in selectedNiche.recommended_features"
          :key="feature"
          class="px-2 py-0.5 text-xs rounded-full bg-n-alpha-2 text-n-slate-11"
        >
          {{ featureLabel(feature) }}
        </span>
      </div>
      <p class="mb-0 text-xs text-n-slate-10">
        {{ t('CRM_NICHES.PIPELINE_NOTE') }}
      </p>
    </div>
  </section>
</template>
