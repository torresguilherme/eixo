<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import AutomationsAPI from 'dashboard/api/automation';
import { CRM_STAGE_TYPES } from 'dashboard/helper/crm/constants';
import Switch from 'dashboard/components-next/switch/Switch.vue';

// "Every new conversation becomes a deal", as incoming leads in a CRM: one
// switch backed by an ordinary automation rule (conversation created ->
// create deal in the first stage), so it can also be seen and tuned on the
// automations page. The create_deal action reuses a contact's open deal, so
// returning customers do not pile up duplicates. Off only deactivates it.
const props = defineProps({
  pipeline: { type: Object, required: true },
});

const { t } = useI18n();

const rule = ref(null);
const isLoading = ref(false);
const isSaving = ref(false);

const stageIds = computed(() =>
  (props.pipeline.pipelineStages || []).map(stage => stage.id)
);
const firstOpenStage = computed(() =>
  (props.pipeline.pipelineStages || []).find(
    stage => stage.stageType === CRM_STAGE_TYPES.OPEN
  )
);
const isOn = computed(() => Boolean(rule.value?.active));

const createsDealHere = item =>
  item.event_name === 'conversation_created' &&
  (item.actions || []).some(
    action =>
      action.action_name === 'create_deal' &&
      stageIds.value.includes(Number(action.action_params?.[0]))
  );

const load = async () => {
  isLoading.value = true;
  try {
    const { data } = await AutomationsAPI.get();
    const rules = (data.payload || []).filter(createsDealHere);
    rule.value = rules.find(item => item.active) || rules[0] || null;
  } catch {
    rule.value = null;
  } finally {
    isLoading.value = false;
  }
};

const turnOn = async () => {
  if (rule.value) {
    const { data } = await AutomationsAPI.update(rule.value.id, {
      active: true,
    });
    return data.payload;
  }
  // Create answers with the rule itself; update wraps it in `payload`.
  const { data } = await AutomationsAPI.create({
    name: t('CRM.AUTO_DEAL.RULE_NAME', { pipeline: props.pipeline.name }),
    description: t('CRM.AUTO_DEAL.RULE_DESCRIPTION'),
    event_name: 'conversation_created',
    active: true,
    conditions: [
      {
        attribute_key: 'status',
        filter_operator: 'not_equal_to',
        values: ['resolved'],
        query_operator: null,
      },
    ],
    actions: [
      { action_name: 'create_deal', action_params: [firstOpenStage.value.id] },
    ],
  });
  return data;
};

const toggle = async value => {
  if (isSaving.value || (value && !firstOpenStage.value)) return;
  isSaving.value = true;
  try {
    rule.value = value
      ? await turnOn()
      : (await AutomationsAPI.update(rule.value.id, { active: false })).data
          .payload;
    useAlert(value ? t('CRM.AUTO_DEAL.ON') : t('CRM.AUTO_DEAL.OFF'));
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
  } finally {
    isSaving.value = false;
  }
};

watch(() => props.pipeline.id, load, { immediate: true });
</script>

<template>
  <label
    class="flex items-center gap-2 text-sm cursor-pointer text-n-slate-11"
    :title="t('CRM.AUTO_DEAL.HINT')"
  >
    <Switch
      :model-value="isOn"
      :disabled="isLoading || isSaving"
      :aria-label="t('CRM.AUTO_DEAL.LABEL')"
      @update:model-value="toggle"
    />
    {{ t('CRM.AUTO_DEAL.LABEL') }}
  </label>
</template>
