<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import Button from 'dashboard/components-next/button/Button.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import RadioCard from 'dashboard/components-next/radioCard/RadioCard.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import AutocompleteInput from 'dashboard/components-next/autocomplete/AutocompleteInput.vue';
import SettingsAccordion from 'dashboard/components-next/Settings/SettingsAccordion.vue';
import { suggestionList } from 'dashboard/helper/suggestions';
import RulesPicker from '../components/RulesPicker.vue';
import FaqEditor from '../components/FaqEditor.vue';
import SegmentedControl from '../components/SegmentedControl.vue';
import {
  TONES,
  LENGTHS,
  EMOJI_MODES,
  NAME_TIMINGS,
  PROFILE_FIELDS,
  countBrackets,
  newSettings,
  withEmojiMode,
} from '../aiAgentDefaults';

const props = defineProps({
  agent: { type: Object, required: true },
});
const emit = defineEmits(['draftSaved']);
const form = ref(null);
const revision = ref(null);
const { t } = useI18n();
const store = useAiAgentsStore();
const saving = ref(false);

const agentNameSuggestions = computed(() =>
  suggestionList(t, 'CRM.SUGGESTIONS.AGENT_NAMES')
);

const profileKey = field => field.replace(/[A-Z]/g, c => `_${c}`).toUpperCase();
const PROFILE_SUGGESTIONS = ['serviceArea', 'paymentMethods', 'deliveryInfo'];
const profileSuggestions = field =>
  PROFILE_SUGGESTIONS.includes(field)
    ? suggestionList(t, `AI_AGENT.PROFILE.SUGGESTIONS.${profileKey(field)}`)
    : [];

const bracketCount = computed(() =>
  form.value ? countBrackets(form.value) : 0
);

// Only the fields the draft controller accepts (per-channel schedule lives in
// the Channels section, where it takes effect at once).
const toDraft = () => ({
  name: form.value.name,
  business_description: form.value.businessDescription,
  instructions: form.value.instructions,
  handoff_message: form.value.handoffMessage,
  use_catalog: form.value.useCatalog,
  settings: {
    tone: form.value.settings.tone,
    reply_length: form.value.settings.replyLength,
    emoji_mode: form.value.settings.emojiMode,
    name_timing: form.value.settings.nameTiming,
    resume_after_close: form.value.settings.resumeAfterClose === true,
    business_type: form.value.settings.businessType,
    address: form.value.settings.address,
    service_area: form.value.settings.serviceArea,
    payment_methods: form.value.settings.paymentMethods,
    delivery_info: form.value.settings.deliveryInfo,
    extra_contact: form.value.settings.extraContact,
    rules: form.value.settings.rules,
    faq: form.value.settings.faq,
  },
});

// What the server holds, to tell the person's unsaved edits apart from it.
const saved = ref('');
const snapshot = () => JSON.stringify(toDraft());

// Other sections change the draft too (publish, discard, restore, documents). The form
// follows what is saved, except for edits not saved yet: those stay, and take the new
// revision only when nobody else changed the behavior meanwhile.
const load = async ({ discardEdits = false } = {}) => {
  try {
    const result = await store.fetchDraft(props.agent.id);
    const config = result.draft?.config || props.agent;
    const edits = form.value;
    const keepEdits =
      !discardEdits && Boolean(edits) && snapshot() !== saved.value;
    form.value = {
      ...config,
      settings: { ...newSettings(), ...withEmojiMode(config.settings || {}) },
    };
    const current = snapshot();
    if (keepEdits) form.value = edits;
    if (keepEdits && current !== saved.value) return;
    revision.value = result.metaRevision;
    saved.value = current;
  } catch (error) {
    useAlert(error.message);
  }
};

const saveDraft = async () => {
  if (!form.value || saving.value) return;
  saving.value = true;
  const sent = snapshot();
  try {
    const result = await store.saveDraft(
      props.agent.id,
      toDraft(),
      revision.value
    );
    revision.value = result.metaRevision;
    saved.value = sent;
    useAlert(t('AI_AGENT.CENTRAL.BEHAVIOR.SAVED_DRAFT'));
    emit('draftSaved');
  } catch (error) {
    useAlert(error.message);
  } finally {
    saving.value = false;
  }
};

onMounted(load);
defineExpose({ reload: load });
</script>

<template>
  <div v-if="form" class="flex flex-col gap-6">
    <!-- Identidade -->
    <section class="flex flex-col gap-4">
      <h2 class="m-0 text-sm font-semibold text-n-slate-12">
        {{ t('AI_AGENT.CENTRAL.BEHAVIOR.IDENTITY') }}
      </h2>
      <AutocompleteInput
        v-model="form.name"
        :suggestions="agentNameSuggestions"
        :label="t('AI_AGENT.BEHAVIOR.NAME_LABEL')"
        :placeholder="t('AI_AGENT.DEFAULTS.NAME')"
      />
      <TextArea
        v-model="form.businessDescription"
        :label="t('AI_AGENT.COMPANY.ABOUT_LABEL')"
        :placeholder="t('AI_AGENT.COMPANY.ABOUT_PLACEHOLDER')"
        :max-length="6000"
        min-height="6rem"
        auto-height
        resize
      />
      <p
        v-if="bracketCount"
        class="flex items-start gap-2 p-3 m-0 text-xs rounded-lg bg-n-amber-2 text-n-amber-11"
      >
        <span class="i-lucide-pencil-line size-4 flex-shrink-0" />
        {{ t('AI_AGENT.COMPANY.BRACKETS', { count: bracketCount }) }}
      </p>
    </section>

    <!-- Comunicação -->
    <section class="flex flex-col gap-4">
      <h2 class="m-0 text-sm font-semibold text-n-slate-12">
        {{ t('AI_AGENT.CENTRAL.BEHAVIOR.COMMUNICATION') }}
      </h2>
      <div class="flex flex-col gap-2">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('AI_AGENT.STYLE.TONE_LABEL') }}
        </span>
        <div class="grid gap-2 sm:grid-cols-3">
          <RadioCard
            v-for="tone in TONES"
            :id="`tone-${tone}`"
            :key="tone"
            :label="t(`AI_AGENT.STYLE.TONES.${tone}.LABEL`)"
            :description="t(`AI_AGENT.STYLE.TONES.${tone}.DESCRIPTION`)"
            :is-active="form.settings.tone === tone"
            @select="form.settings.tone = tone"
          />
        </div>
      </div>
      <SegmentedControl
        v-model="form.settings.replyLength"
        :label="t('AI_AGENT.STYLE.LENGTH_LABEL')"
        :options="LENGTHS"
        :option-label="key => t(`AI_AGENT.STYLE.LENGTHS.${key}`)"
      />
      <SegmentedControl
        v-model="form.settings.emojiMode"
        :label="t('AI_AGENT.STYLE.EMOJIS_LABEL')"
        :options="EMOJI_MODES"
        :option-label="key => t(`AI_AGENT.STYLE.EMOJI_MODES.${key}`)"
        :help="
          t(
            `AI_AGENT.STYLE.EMOJI_HELP.${form.settings.emojiMode || 'moderate'}`
          )
        "
        :emphasis="form.settings.emojiMode === 'never'"
      />
    </section>

    <!-- Condução do atendimento -->
    <section class="flex flex-col gap-4">
      <h2 class="m-0 text-sm font-semibold text-n-slate-12">
        {{ t('AI_AGENT.CENTRAL.BEHAVIOR.CONDUCT') }}
      </h2>
      <SegmentedControl
        v-model="form.settings.nameTiming"
        :label="t('AI_AGENT.STYLE.NAME_TIMING_LABEL')"
        :options="NAME_TIMINGS"
        :option-label="key => t(`AI_AGENT.STYLE.NAME_TIMINGS.${key}`)"
        :help="t(`AI_AGENT.STYLE.NAME_TIMING_HELP.${form.settings.nameTiming}`)"
      />
      <RulesPicker v-model="form.settings.rules" />
      <TextArea
        v-model="form.handoffMessage"
        :label="t('AI_AGENT.BEHAVIOR.HANDOFF_LABEL')"
        :placeholder="t('AI_AGENT.BEHAVIOR.HANDOFF_PLACEHOLDER')"
        :max-length="1000"
        min-height="4rem"
      />
      <div class="flex items-start justify-between gap-4">
        <div class="flex flex-col gap-1">
          <span class="text-sm font-medium text-n-slate-12">
            {{ t('AI_AGENT.BEHAVIOR.RESUME_LABEL') }}
          </span>
          <span id="resume-help" class="text-xs text-n-slate-11">
            {{ t('AI_AGENT.BEHAVIOR.RESUME_HELP') }}
          </span>
        </div>
        <Switch
          v-model="form.settings.resumeAfterClose"
          :aria-label="t('AI_AGENT.BEHAVIOR.RESUME_LABEL')"
          aria-describedby="resume-help"
          class="mt-0.5"
        />
      </div>
    </section>

    <!-- Instruções avançadas (recolhidas) -->
    <SettingsAccordion
      :title="t('AI_AGENT.CENTRAL.BEHAVIOR.ADVANCED')"
      :default-open="false"
    >
      <div class="flex flex-col gap-4">
        <TextArea
          v-model="form.instructions"
          :label="t('AI_AGENT.COMPANY.RULES_LABEL')"
          :placeholder="t('AI_AGENT.COMPANY.RULES_PLACEHOLDER')"
          :max-length="4000"
          min-height="4rem"
          auto-height
          resize
        />
        <FaqEditor v-model="form.settings.faq" />
        <label class="flex items-center justify-between gap-3">
          <span class="text-sm text-n-slate-12">
            {{ t('AI_AGENT.COMPANY.CATALOG_LABEL') }}
          </span>
          <Switch v-model="form.useCatalog" />
        </label>
        <span class="text-xs text-n-slate-11">
          {{ t('AI_AGENT.COMPANY.CATALOG_HELP') }}
        </span>
        <div class="grid gap-3 sm:grid-cols-2">
          <AutocompleteInput
            v-for="field in PROFILE_FIELDS"
            :key="field"
            v-model="form.settings[field]"
            :class="{ 'sm:col-span-2': field === 'address' }"
            :suggestions="profileSuggestions(field)"
            :label="t(`AI_AGENT.PROFILE.${profileKey(field)}`)"
            :placeholder="
              t(`AI_AGENT.PROFILE.${profileKey(field)}_PLACEHOLDER`)
            "
            :maxlength="1000"
          />
        </div>
      </div>
    </SettingsAccordion>

    <div class="flex items-center gap-2">
      <Button
        :label="t('AI_AGENT.CENTRAL.BEHAVIOR.SAVE_DRAFT')"
        :is-loading="saving"
        @click="saveDraft"
      />
      <span class="text-xs text-n-slate-11">
        {{ t('AI_AGENT.CENTRAL.BEHAVIOR.SAVE_HELP') }}
      </span>
    </div>
  </div>
  <div v-else class="text-sm text-n-slate-11">
    {{ t('AI_AGENT.CENTRAL.LOADING') }}
  </div>
</template>
