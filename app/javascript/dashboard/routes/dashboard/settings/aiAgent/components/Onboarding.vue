<script setup>
import { ref, computed } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import RadioCard from 'dashboard/components-next/radioCard/RadioCard.vue';
import { TONES, TEMPLATES } from '../aiAgentDefaults';

const props = defineProps({
  inboxes: { type: Array, required: true },
});
const emit = defineEmits(['created']);
const { t } = useI18n();
const store = useAiAgentsStore();

const dialog = ref(null);
const step = ref(0);
const saving = ref(false);
const form = ref(null);
const draft = ref({ name: '', text: '' });

const STEPS = ['IDENTITY', 'KNOWLEDGE', 'CONNECTION'];

const channelOptions = computed(() =>
  props.inboxes.map(inbox => ({ value: inbox.id, label: inbox.name }))
);

const open = () => {
  step.value = 0;
  form.value = {
    name: '',
    businessDescription: '',
    tone: 'friendly',
    inboxId: props.inboxes[0]?.id || null,
    enabled: false,
  };
  draft.value = { name: '', text: '' };
  dialog.value?.open();
};

// Always lands as a draft: onboarding never turns the agent on by itself.
async function finish() {
  saving.value = true;
  const created = await store.save({
    inboxId: form.value.inboxId,
    enabled: false,
    draft: true,
    name: form.value.name,
    businessDescription: form.value.businessDescription,
    settings: { tone: form.value.tone, emojiMode: 'moderate' },
  });
  if (created instanceof Error) {
    saving.value = false;
    useAlert(created.message);
    return;
  }
  // The knowledge typed here becomes a source of the new agent, still a draft.
  if (draft.value.name.trim() && draft.value.text.trim()) {
    await store.createKnowledgeSource(created.id, {
      kind: 'text',
      name: draft.value.name.trim(),
      text: draft.value.text,
    });
  }
  saving.value = false;
  useAlert(t('AI_AGENT.CENTRAL.ONBOARDING.SAVED'));
  dialog.value?.close();
  emit('created', created);
}

const next = () => {
  if (step.value < STEPS.length - 1) {
    step.value += 1;
  } else {
    finish();
  }
};

const back = () => {
  if (step.value > 0) step.value -= 1;
};

const applyBusiness = template => {
  if (!form.value) return;
  if (!form.value.businessDescription.trim()) {
    form.value.businessDescription = t(`AI_AGENT.TEMPLATES.${template}.ABOUT`, {
      name: form.value.name || t('AI_AGENT.DEFAULTS.NAME'),
    });
  }
};

defineExpose({ open });
</script>

<template>
  <Dialog
    ref="dialog"
    type="edit"
    width="2xl"
    position="top"
    :title="t('AI_AGENT.CENTRAL.ONBOARDING.TITLE')"
    :description="t('AI_AGENT.CENTRAL.ONBOARDING.SUBTITLE')"
    :disable-close="saving"
  >
    <!-- Step indicator -->
    <ol class="flex flex-wrap items-center gap-2 m-0 list-none">
      <li
        v-for="(name, index) in STEPS"
        :key="name"
        class="flex items-center gap-1.5 text-xs"
        :class="
          index === step ? 'text-n-slate-12 font-medium' : 'text-n-slate-11'
        "
      >
        <span
          class="flex items-center justify-center rounded-full size-5"
          :class="
            index <= step ? 'bg-n-brand-solid text-white' : 'bg-n-alpha-2'
          "
        >
          {{ index + 1 }}
        </span>
        {{ t(`AI_AGENT.CENTRAL.ONBOARDING.STEPS.${name}`) }}
        <span
          v-if="index < STEPS.length - 1"
          class="i-lucide-chevron-right size-3.5"
        />
      </li>
    </ol>

    <!-- 1. Identity -->
    <div v-if="step === 0" class="flex flex-col gap-4">
      <Input
        v-model="form.name"
        :label="t('AI_AGENT.BEHAVIOR.NAME_LABEL')"
        :placeholder="t('AI_AGENT.DEFAULTS.NAME')"
        :maxlength="80"
      />
      <TextArea
        v-model="form.businessDescription"
        :label="t('AI_AGENT.COMPANY.ABOUT_LABEL')"
        :placeholder="t('AI_AGENT.COMPANY.ABOUT_PLACEHOLDER')"
        :max-length="6000"
        min-height="6rem"
        resize
        auto-height
      />
      <div class="flex flex-wrap gap-2">
        <button
          v-for="template in TEMPLATES"
          :key="template.key"
          type="button"
          class="px-2.5 py-1 text-xs rounded-md bg-n-alpha-2 text-n-slate-11 hover:text-n-slate-12"
          @click="applyBusiness(template.key)"
        >
          {{ t(`AI_AGENT.TEMPLATES.${template.key}.NAME`) }}
        </button>
      </div>
      <div class="grid gap-2 sm:grid-cols-3">
        <RadioCard
          v-for="tone in TONES"
          :id="`onb-tone-${tone}`"
          :key="tone"
          :label="t(`AI_AGENT.STYLE.TONES.${tone}.LABEL`)"
          :description="t(`AI_AGENT.STYLE.TONES.${tone}.DESCRIPTION`)"
          :is-active="form.tone === tone"
          @select="form.tone = tone"
        />
      </div>
    </div>

    <!-- 2. Knowledge -->
    <div v-else-if="step === 1" class="flex flex-col gap-4">
      <p class="m-0 text-sm text-n-slate-11">
        {{ t('AI_AGENT.CENTRAL.ONBOARDING.KNOWLEDGE_HELP') }}
      </p>
      <Input
        v-model="draft.name"
        :label="t('AI_AGENT.CENTRAL.KNOWLEDGE.TEXT_NAME')"
        :placeholder="
          t('AI_AGENT.CENTRAL.ONBOARDING.KNOWLEDGE_NAME_PLACEHOLDER')
        "
        :maxlength="255"
      />
      <TextArea
        v-model="draft.text"
        :label="t('AI_AGENT.CENTRAL.KNOWLEDGE.TEXT_BODY')"
        min-height="8rem"
        resize
        auto-height
      />
    </div>

    <!-- 3. Connection and test -->
    <div v-else class="flex flex-col gap-4">
      <p class="m-0 text-sm text-n-slate-11">
        {{ t('AI_AGENT.CENTRAL.ONBOARDING.CONNECTION_HELP') }}
      </p>
      <label class="flex flex-col gap-1.5">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('AI_AGENT.CENTRAL.ONBOARDING.CHANNEL') }}
        </span>
        <Select
          v-model="form.inboxId"
          :placeholder="t('AI_AGENT.CENTRAL.CHANNELS.ATTACH')"
          :options="channelOptions"
        />
      </label>
      <p
        class="flex items-start gap-2 p-3 m-0 text-xs rounded-lg bg-n-blue-2 text-n-blue-11"
      >
        <span class="i-lucide-shield-check size-4 flex-shrink-0" />
        {{ t('AI_AGENT.CENTRAL.ONBOARDING.CONNECTION_NOTICE') }}
      </p>
      <p class="m-0 text-xs text-n-slate-11">
        {{ t('AI_AGENT.CENTRAL.ONBOARDING.TEST_HINT') }}
      </p>
    </div>

    <template #footer>
      <div class="flex items-center justify-between w-full gap-3">
        <Button
          v-if="step > 0"
          variant="faded"
          color="slate"
          type="button"
          :label="t('AI_AGENT.CENTRAL.ONBOARDING.BACK')"
          :disabled="saving"
          @click="back"
        />
        <span v-else />
        <Button
          type="button"
          :label="
            step < STEPS.length - 1
              ? t('AI_AGENT.CENTRAL.ONBOARDING.NEXT')
              : t('AI_AGENT.CENTRAL.ONBOARDING.FINISH')
          "
          :is-loading="saving"
          :disabled="step === 2 && !form?.inboxId"
          @click="next"
        />
      </div>
    </template>
  </Dialog>
</template>
