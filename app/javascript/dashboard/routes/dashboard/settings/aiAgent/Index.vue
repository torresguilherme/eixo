<script setup>
import { ref, computed, watch, onMounted } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import { useAlert } from 'dashboard/composables';
import { useMapGetter } from 'dashboard/composables/store';
import { useAccount } from 'dashboard/composables/useAccount';
import { useAiAgentsStore } from 'dashboard/stores/aiAgents';
import SettingsLayout from '../SettingsLayout.vue';
import BaseSettingsHeader from '../components/BaseSettingsHeader.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import AutocompleteInput from 'dashboard/components-next/autocomplete/AutocompleteInput.vue';
import { suggestionList } from 'dashboard/helper/suggestions';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import Switch from 'dashboard/components-next/switch/Switch.vue';
import RadioCard from 'dashboard/components-next/radioCard/RadioCard.vue';
import StepCard from './components/StepCard.vue';
import ProviderStep from './components/ProviderStep.vue';
import TestChat from './components/TestChat.vue';
import TemplatePicker from './components/TemplatePicker.vue';
import FaqEditor from './components/FaqEditor.vue';
import RulesPicker from './components/RulesPicker.vue';
import KnowledgeBase from './components/KnowledgeBase.vue';
import {
  newAgent,
  newSettings,
  agentInboxes,
  buildBusinessDescription,
  applyTemplate,
  countBrackets,
  TONES,
  LENGTHS,
  EMOJI_MODES,
  NAME_TIMINGS,
  withEmojiMode,
  PROFILE_FIELDS,
} from './aiAgentDefaults';

const { t } = useI18n();
const agentNameSuggestions = computed(() =>
  suggestionList(t, 'CRM.SUGGESTIONS.AGENT_NAMES')
);
const route = useRoute();
const router = useRouter();
const store = useAiAgentsStore();
const { currentAccount, accountScopedRoute } = useAccount();
const allInboxes = useMapGetter('inboxes/getInboxes');

const inboxes = computed(() => agentInboxes(allInboxes.value));
const form = ref(newAgent(t, null, null));
const loading = ref(true);

const SCHEDULES = ['always', 'outside_business_hours'];

const selectedInbox = computed(() =>
  inboxes.value.find(inbox => inbox.id === form.value.inboxId)
);
const savedAgent = computed(() =>
  form.value.inboxId ? store.getAgentForInbox(form.value.inboxId) : null
);
const withSettings = agent => ({
  ...agent,
  settings: { ...newSettings(), ...withEmojiMode(agent.settings || {}) },
});
const isDirty = computed(() => {
  const saved = savedAgent.value;
  if (!saved) return true;
  const settingsChanged =
    JSON.stringify(withSettings(saved).settings) !==
    JSON.stringify(form.value.settings);
  return (
    settingsChanged ||
    [
      'name',
      'schedule',
      'businessDescription',
      'instructions',
      'handoffMessage',
      'useCatalog',
    ].some(key => (saved[key] ?? '') !== (form.value[key] ?? ''))
  );
});
// Done once the company wrote something of its own over the starting text.
const companyDone = computed(() => {
  const text = (form.value.businessDescription || '').trim();
  const template = buildBusinessDescription(t, currentAccount.value).trim();
  return (
    text.length > 40 && text !== template && countBrackets(form.value) === 0
  );
});
const resetKey = computed(() =>
  JSON.stringify([
    form.value.inboxId,
    form.value.businessDescription,
    form.value.instructions,
    form.value.useCatalog,
    form.value.name,
    form.value.settings,
  ])
);

const profileKey = field => field.replace(/[A-Z]/g, c => `_${c}`).toUpperCase();
const PROFILE_SUGGESTIONS = ['serviceArea', 'paymentMethods', 'deliveryInfo'];
const profileSuggestions = field =>
  PROFILE_SUGGESTIONS.includes(field)
    ? suggestionList(t, `AI_AGENT.PROFILE.SUGGESTIONS.${profileKey(field)}`)
    : [];
const bracketCount = computed(() => countBrackets(form.value));

// The form before the last template, so applying one can be undone.
const beforeTemplate = ref(null);
const useTemplate = template => {
  beforeTemplate.value = JSON.parse(JSON.stringify(form.value));
  form.value = applyTemplate(t, form.value, template, currentAccount.value);
};
const undoTemplate = () => {
  form.value = beforeTemplate.value;
  beforeTemplate.value = null;
};

const loadInbox = inboxId => {
  const saved = inboxId ? store.getAgentForInbox(inboxId) : null;
  form.value = saved
    ? withSettings(saved)
    : newAgent(t, currentAccount.value, inboxId);
  beforeTemplate.value = null;
};

const pickInbox = inboxId => {
  if (inboxId === form.value.inboxId) return;
  loadInbox(inboxId);
  router.replace({ query: { ...route.query, inboxId } });
};

const firstInboxToShow = () => {
  const fromQuery = Number(route.query.inboxId);
  if (inboxes.value.some(inbox => inbox.id === fromQuery)) return fromQuery;
  return (store.getAgents[0] || {}).inboxId || inboxes.value[0]?.id || null;
};

onMounted(async () => {
  try {
    await store.fetch();
  } catch (error) {
    useAlert(error.message);
  } finally {
    loadInbox(firstInboxToShow());
    loading.value = false;
  }
});

watch(
  () => inboxes.value.length,
  () => {
    if (!loading.value && !form.value.inboxId) loadInbox(firstInboxToShow());
  }
);

const save = async ({ enabled } = {}) => {
  if (!form.value.inboxId) return;
  try {
    const saved = await store.save({
      ...form.value,
      enabled: enabled ?? form.value.enabled,
    });
    form.value = withSettings(saved);
    beforeTemplate.value = null;
    useAlert(
      enabled === undefined
        ? t('AI_AGENT.SAVED')
        : t(enabled ? 'AI_AGENT.ACTIVATED' : 'AI_AGENT.DEACTIVATED')
    );
  } catch (error) {
    useAlert(error.message || t('AI_AGENT.SAVE_ERROR'));
  }
};

const runPreview = (messages, memory) =>
  store.preview(form.value, messages, memory);

const inboxIcon = inbox =>
  inbox.channel_type === 'Channel::Whatsapp'
    ? 'i-ri-whatsapp-line'
    : 'i-lucide-message-circle';
</script>

<template>
  <SettingsLayout :is-loading="loading" :no-records-found="false">
    <template #header>
      <BaseSettingsHeader
        :title="t('AI_AGENT.HEADER')"
        :description="t('AI_AGENT.DESCRIPTION')"
      />
    </template>
    <template #body>
      <div
        v-if="!inboxes.length"
        class="flex flex-col items-center gap-3 px-6 py-12 text-center rounded-lg outline outline-1 outline-n-weak bg-n-solid-1"
      >
        <span class="i-ri-whatsapp-line size-10 text-n-teal-10" />
        <h3 class="text-base font-semibold text-n-slate-12">
          {{ t('AI_AGENT.NO_INBOX.TITLE') }}
        </h3>
        <p class="text-sm text-n-slate-11 max-w-md">
          {{ t('AI_AGENT.NO_INBOX.DESCRIPTION') }}
        </p>
        <Button
          :label="t('AI_AGENT.NO_INBOX.ACTION')"
          icon="i-lucide-plus"
          @click="router.push(accountScopedRoute('settings_inbox_new'))"
        />
      </div>

      <div v-else class="grid gap-6 pb-8 lg:grid-cols-[minmax(0,1fr)_22rem]">
        <div class="flex flex-col gap-4">
          <ProviderStep
            :provider="store.provider"
            :save-provider="store.saveProvider"
            :list-models="store.listModels"
          />

          <StepCard
            :number="2"
            :done="Boolean(savedAgent)"
            :title="t('AI_AGENT.INBOX.TITLE')"
            :description="t('AI_AGENT.INBOX.DESCRIPTION')"
          >
            <div class="grid gap-2 sm:grid-cols-2">
              <button
                v-for="inbox in inboxes"
                :key="inbox.id"
                type="button"
                class="flex items-center gap-3 p-3 text-left rounded-lg outline outline-1 transition-colors"
                :class="
                  inbox.id === form.inboxId
                    ? 'outline-n-teal-9 bg-n-teal-2'
                    : 'outline-n-weak hover:bg-n-alpha-1'
                "
                @click="pickInbox(inbox.id)"
              >
                <span
                  :class="inboxIcon(inbox)"
                  class="size-5 text-n-slate-11"
                />
                <span class="flex-1 min-w-0">
                  <span
                    class="block text-sm font-medium truncate text-n-slate-12"
                  >
                    {{ inbox.name }}
                  </span>
                  <span class="block text-xs text-n-slate-10">
                    {{
                      store.getAgentForInbox(inbox.id)?.enabled
                        ? t('AI_AGENT.INBOX.ACTIVE')
                        : t('AI_AGENT.INBOX.INACTIVE')
                    }}
                  </span>
                </span>
                <span
                  v-if="store.getAgentForInbox(inbox.id)?.enabled"
                  class="rounded-full size-2 bg-n-teal-9"
                />
              </button>
            </div>
          </StepCard>

          <StepCard
            :number="3"
            :done="companyDone"
            :title="t('AI_AGENT.COMPANY.TITLE')"
            :description="t('AI_AGENT.COMPANY.DESCRIPTION')"
          >
            <TemplatePicker
              :current="form.settings.businessType"
              @apply="useTemplate"
            />
            <p
              v-if="beforeTemplate"
              class="flex flex-wrap items-center gap-2 px-3 py-2 m-0 text-xs rounded-lg bg-n-alpha-1 text-n-slate-11"
            >
              <span class="flex-1 min-w-0">
                {{
                  t('AI_AGENT.TEMPLATES.APPLIED', {
                    name: t(
                      `AI_AGENT.TEMPLATES.${form.settings.businessType}.NAME`
                    ),
                  })
                }}
              </span>
              <Button
                link
                xs
                :label="t('AI_AGENT.TEMPLATES.UNDO')"
                @click="undoTemplate"
              />
            </p>
            <TextArea
              v-model="form.businessDescription"
              :label="t('AI_AGENT.COMPANY.ABOUT_LABEL')"
              :placeholder="t('AI_AGENT.COMPANY.ABOUT_PLACEHOLDER')"
              :max-length="6000"
              min-height="8rem"
              max-height="24rem"
              auto-height
              resize
            />
            <div class="flex flex-col gap-2">
              <div class="flex flex-col gap-0.5">
                <span class="text-sm font-medium text-n-slate-12">
                  {{ t('AI_AGENT.PROFILE.TITLE') }}
                </span>
                <span class="text-xs text-n-slate-11">
                  {{ t('AI_AGENT.PROFILE.HELP') }}
                </span>
              </div>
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
            <FaqEditor v-model="form.settings.faq" />
            <p
              v-if="bracketCount"
              class="flex items-start gap-2 p-3 m-0 text-xs rounded-lg bg-n-amber-2 text-n-amber-11"
            >
              <span class="i-lucide-pencil-line size-4 flex-shrink-0" />
              {{ t('AI_AGENT.COMPANY.BRACKETS', { count: bracketCount }) }}
            </p>
            <label
              class="flex items-start justify-between gap-4 cursor-pointer"
            >
              <span class="flex flex-col gap-0.5">
                <span class="text-sm font-medium text-n-slate-12">
                  {{ t('AI_AGENT.COMPANY.CATALOG_LABEL') }}
                </span>
                <span class="text-xs text-n-slate-11">
                  {{ t('AI_AGENT.COMPANY.CATALOG_HELP') }}
                </span>
              </span>
              <Switch v-model="form.useCatalog" />
            </label>
            <KnowledgeBase
              v-if="savedAgent"
              :key="savedAgent.id"
              :agent-id="savedAgent.id"
            />
          </StepCard>

          <StepCard
            :number="4"
            :done="Boolean(savedAgent)"
            :title="t('AI_AGENT.BEHAVIOR.TITLE')"
            :description="t('AI_AGENT.BEHAVIOR.DESCRIPTION')"
          >
            <AutocompleteInput
              v-model="form.name"
              :suggestions="agentNameSuggestions"
              :label="t('AI_AGENT.BEHAVIOR.NAME_LABEL')"
              :placeholder="t('AI_AGENT.DEFAULTS.NAME')"
            />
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
            <div class="flex flex-wrap items-end justify-between gap-4">
              <div class="flex flex-col gap-2">
                <span class="text-sm font-medium text-n-slate-12">
                  {{ t('AI_AGENT.STYLE.LENGTH_LABEL') }}
                </span>
                <div
                  class="inline-flex p-0.5 rounded-lg bg-n-alpha-2"
                  role="radiogroup"
                >
                  <button
                    v-for="length in LENGTHS"
                    :key="length"
                    type="button"
                    role="radio"
                    :aria-checked="form.settings.replyLength === length"
                    class="px-3 py-1 text-sm rounded-md transition-colors"
                    :class="
                      form.settings.replyLength === length
                        ? 'bg-n-solid-1 text-n-slate-12 font-medium shadow-[0_1px_2px_rgba(0,0,0,0.08)]'
                        : 'text-n-slate-11 hover:text-n-slate-12'
                    "
                    @click="form.settings.replyLength = length"
                  >
                    {{ t(`AI_AGENT.STYLE.LENGTHS.${length}`) }}
                  </button>
                </div>
              </div>
              <div class="flex flex-col gap-2">
                <span
                  id="ai-agent-emoji-label"
                  class="text-sm font-medium text-n-slate-12"
                >
                  {{ t('AI_AGENT.STYLE.EMOJIS_LABEL') }}
                </span>
                <div
                  class="inline-flex p-0.5 rounded-lg bg-n-alpha-2"
                  role="radiogroup"
                  aria-labelledby="ai-agent-emoji-label"
                >
                  <button
                    v-for="mode in EMOJI_MODES"
                    :key="mode"
                    type="button"
                    role="radio"
                    :aria-checked="form.settings.emojiMode === mode"
                    class="px-3 py-1 text-sm rounded-md transition-colors"
                    :class="
                      form.settings.emojiMode === mode
                        ? 'bg-n-solid-1 text-n-slate-12 font-medium shadow-[0_1px_2px_rgba(0,0,0,0.08)]'
                        : 'text-n-slate-11 hover:text-n-slate-12'
                    "
                    @click="form.settings.emojiMode = mode"
                  >
                    {{ t(`AI_AGENT.STYLE.EMOJI_MODES.${mode}`) }}
                  </button>
                </div>
                <span class="text-xs text-n-slate-11">
                  {{
                    t(
                      `AI_AGENT.STYLE.EMOJI_HELP.${form.settings.emojiMode || 'moderate'}`
                    )
                  }}
                </span>
              </div>
              <div class="flex flex-col gap-2">
                <span
                  id="ai-agent-name-timing-label"
                  class="text-sm font-medium text-n-slate-12"
                >
                  {{ t('AI_AGENT.STYLE.NAME_TIMING_LABEL') }}
                </span>
                <div
                  class="inline-flex p-0.5 rounded-lg bg-n-alpha-2 self-start"
                  role="radiogroup"
                  aria-labelledby="ai-agent-name-timing-label"
                >
                  <button
                    v-for="timing in NAME_TIMINGS"
                    :key="timing"
                    type="button"
                    role="radio"
                    :aria-checked="form.settings.nameTiming === timing"
                    class="px-3 py-1 text-sm rounded-md transition-colors"
                    :class="
                      form.settings.nameTiming === timing
                        ? 'bg-n-solid-1 text-n-slate-12 font-medium shadow-[0_1px_2px_rgba(0,0,0,0.08)]'
                        : 'text-n-slate-11 hover:text-n-slate-12'
                    "
                    @click="form.settings.nameTiming = timing"
                  >
                    {{ t(`AI_AGENT.STYLE.NAME_TIMINGS.${timing}`) }}
                  </button>
                </div>
                <span class="text-xs text-n-slate-11">
                  {{
                    t(
                      `AI_AGENT.STYLE.NAME_TIMING_HELP.${form.settings.nameTiming}`
                    )
                  }}
                </span>
              </div>
            </div>
            <div class="flex flex-col gap-2">
              <span class="text-sm font-medium text-n-slate-12">
                {{ t('AI_AGENT.BEHAVIOR.SCHEDULE_LABEL') }}
              </span>
              <div class="grid gap-2 sm:grid-cols-2">
                <RadioCard
                  v-for="schedule in SCHEDULES"
                  :id="schedule"
                  :key="schedule"
                  :label="t(`AI_AGENT.BEHAVIOR.SCHEDULES.${schedule}.LABEL`)"
                  :description="
                    t(`AI_AGENT.BEHAVIOR.SCHEDULES.${schedule}.DESCRIPTION`)
                  "
                  :is-active="form.schedule === schedule"
                  @select="form.schedule = schedule"
                />
              </div>
              <p
                v-if="
                  form.schedule === 'outside_business_hours' &&
                  selectedInbox &&
                  !selectedInbox.working_hours_enabled
                "
                class="flex items-start gap-2 p-3 text-xs rounded-lg bg-n-amber-2 text-n-amber-11"
              >
                <span class="i-lucide-clock size-4 flex-shrink-0" />
                {{ t('AI_AGENT.BEHAVIOR.NO_HOURS') }}
              </p>
            </div>
            <RulesPicker v-model="form.settings.rules" />
            <TextArea
              v-model="form.instructions"
              :label="t('AI_AGENT.COMPANY.RULES_LABEL')"
              :placeholder="t('AI_AGENT.COMPANY.RULES_PLACEHOLDER')"
              :max-length="4000"
              min-height="4rem"
              auto-height
              resize
            />
            <TextArea
              v-model="form.handoffMessage"
              :label="t('AI_AGENT.BEHAVIOR.HANDOFF_LABEL')"
              :placeholder="t('AI_AGENT.BEHAVIOR.HANDOFF_PLACEHOLDER')"
              :max-length="1000"
              min-height="4rem"
            />
            <ul
              class="flex flex-col gap-1.5 p-4 m-0 text-xs list-none rounded-lg bg-n-alpha-1 text-n-slate-11"
            >
              <li class="flex gap-2">
                <span class="i-lucide-user-round-check size-4 text-n-teal-10" />
                {{ t('AI_AGENT.BEHAVIOR.RULE_HANDOFF') }}
              </li>
              <li class="flex gap-2">
                <span class="i-lucide-hand size-4 text-n-teal-10" />
                {{ t('AI_AGENT.BEHAVIOR.RULE_TEAM') }}
              </li>
              <li class="flex gap-2">
                <span class="i-lucide-shield size-4 text-n-teal-10" />
                {{ t('AI_AGENT.BEHAVIOR.RULE_FACTS') }}
              </li>
            </ul>
          </StepCard>

          <StepCard
            :number="5"
            :done="Boolean(savedAgent?.enabled)"
            :title="t('AI_AGENT.ACTIVATE.TITLE')"
            :description="t('AI_AGENT.ACTIVATE.DESCRIPTION')"
          >
            <p
              v-if="!store.apiKeyConfigured"
              class="flex items-start gap-2 p-3 text-xs rounded-lg bg-n-amber-2 text-n-amber-11"
            >
              <span class="i-lucide-key-round size-4 flex-shrink-0" />
              {{ t('AI_AGENT.ACTIVATE.NEEDS_KEY') }}
            </p>
            <div class="flex flex-wrap items-center gap-2">
              <Button
                v-if="!savedAgent?.enabled"
                icon="i-lucide-power"
                :label="
                  t('AI_AGENT.ACTIVATE.ON', {
                    inbox: selectedInbox?.name || '',
                  })
                "
                :disabled="!store.apiKeyConfigured || !form.inboxId"
                :is-loading="store.uiFlags.saving"
                @click="save({ enabled: true })"
              />
              <Button
                v-else
                outline
                ruby
                icon="i-lucide-power-off"
                :label="t('AI_AGENT.ACTIVATE.OFF')"
                :is-loading="store.uiFlags.saving"
                @click="save({ enabled: false })"
              />
              <Button
                v-if="savedAgent && isDirty"
                outline
                :label="t('AI_AGENT.ACTIVATE.SAVE_CHANGES')"
                :is-loading="store.uiFlags.saving"
                @click="save()"
              />
              <Button
                v-if="!savedAgent"
                ghost
                slate
                :label="t('AI_AGENT.ACTIVATE.SAVE_DRAFT')"
                :disabled="!form.inboxId"
                @click="save({ enabled: false })"
              />
            </div>
            <p
              v-if="savedAgent?.enabled"
              class="flex items-center gap-2 text-sm text-n-teal-11"
            >
              <span class="i-lucide-circle-check size-4" />
              {{
                t('AI_AGENT.ACTIVATE.RUNNING', {
                  inbox: selectedInbox?.name || '',
                })
              }}
            </p>
          </StepCard>
        </div>

        <aside class="flex flex-col gap-3 lg:sticky lg:top-4 lg:self-start">
          <TestChat
            :agent-name="form.name"
            :can-test="store.apiKeyConfigured && Boolean(form.inboxId)"
            :run-preview="runPreview"
            :reset-key="resetKey"
          />
          <p class="px-1 text-xs text-n-slate-10">
            {{ t('AI_AGENT.TEST.NOTE') }}
          </p>
        </aside>
      </div>
    </template>
  </SettingsLayout>
</template>
