<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import Input from 'dashboard/components-next/input/Input.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import AutocompleteInput from 'dashboard/components-next/autocomplete/AutocompleteInput.vue';
import StepCard from './StepCard.vue';

// Which AI the company uses: any provider (aggregators such as OpenRouter give
// many AIs with one key) or any OpenAI-compatible address, with its own key
// and a model picked from the provider's list.
const props = defineProps({
  // { configured, provider, model, apiBase, keyHint, providers: [...] }
  provider: { type: Object, required: true },
  saveProvider: { type: Function, required: true },
  listModels: { type: Function, required: true },
});

const { t } = useI18n();

const FEATURED = ['openrouter', 'openai', 'anthropic', 'gemini'];
const MODELS_DEBOUNCE_MS = 500;

const editing = ref(false);
const saving = ref(false);
const form = ref({
  provider: 'openrouter',
  apiKey: '',
  apiBase: '',
  model: '',
});
const models = ref([]);
const modelsState = ref('idle'); // idle | loading | ok | unauthorized | unavailable | unsafe
let modelsTimer = null;

const providers = computed(() => props.provider.providers || []);
const current = computed(() =>
  providers.value.find(item => item.id === form.value.provider)
);
const savedName = computed(
  () =>
    providers.value.find(item => item.id === props.provider.provider)?.name ||
    props.provider.provider
);
const isCustom = computed(() => form.value.provider === 'custom');
// The saved key is kept when the provider stays the same.
const keepsSavedKey = computed(
  () =>
    props.provider.configured &&
    props.provider.provider === form.value.provider &&
    !form.value.apiKey.trim()
);
const canSave = computed(
  () =>
    (form.value.apiKey.trim() || keepsSavedKey.value) &&
    (!isCustom.value || form.value.apiBase.trim().startsWith('https://'))
);
const showForm = computed(() => !props.provider.configured || editing.value);

const featured = computed(() =>
  FEATURED.map(id => providers.value.find(item => item.id === id)).filter(
    Boolean
  )
);
const others = computed(() =>
  providers.value.filter(item => !FEATURED.includes(item.id))
);

const modelSuggestions = computed(() => {
  const list = [...models.value];
  const fallback = current.value?.defaultModel;
  if (fallback && !list.includes(fallback)) list.unshift(fallback);
  return list;
});

const modelMessage = computed(() => {
  const key = {
    loading: 'AI_AGENT.PROVIDER.MODELS_LOADING',
    ok: 'AI_AGENT.PROVIDER.MODELS_OK',
    unauthorized: 'AI_AGENT.PROVIDER.MODELS_UNAUTHORIZED',
    unsafe: 'AI_AGENT.PROVIDER.MODELS_UNSAFE',
    unavailable: 'AI_AGENT.PROVIDER.MODELS_UNAVAILABLE',
  }[modelsState.value];
  return key
    ? t(key, { count: models.value.length })
    : t('AI_AGENT.PROVIDER.MODEL_HINT');
});

const payload = () => ({
  provider: form.value.provider,
  api_key: form.value.apiKey.trim() || undefined,
  api_base: isCustom.value ? form.value.apiBase.trim() : undefined,
  model: form.value.model.trim() || undefined,
});

const loadModels = async () => {
  if (!form.value.apiKey.trim() && !keepsSavedKey.value) {
    models.value = [];
    modelsState.value = 'idle';
    return;
  }
  if (isCustom.value && !form.value.apiBase.trim().startsWith('https://')) {
    return;
  }
  modelsState.value = 'loading';
  const result = await props.listModels(payload());
  models.value = result.models;
  modelsState.value = result.status;
};

const scheduleModels = () => {
  clearTimeout(modelsTimer);
  modelsTimer = setTimeout(loadModels, MODELS_DEBOUNCE_MS);
};

const choose = id => {
  if (form.value.provider === id) return;
  form.value.provider = id;
  form.value.model =
    id === props.provider.provider ? props.provider.model || '' : '';
  models.value = [];
  modelsState.value = 'idle';
  scheduleModels();
};

const startEditing = () => {
  form.value = {
    provider: props.provider.provider || 'openrouter',
    apiKey: '',
    apiBase: props.provider.apiBase || '',
    model: props.provider.model || '',
  };
  editing.value = true;
  scheduleModels();
};

const save = async () => {
  if (!canSave.value) return;
  saving.value = true;
  try {
    await props.saveProvider(payload());
    form.value.apiKey = '';
    editing.value = false;
    useAlert(t('AI_AGENT.PROVIDER.SAVED'));
  } catch (error) {
    useAlert(error.message || t('AI_AGENT.PROVIDER.INVALID'));
  } finally {
    saving.value = false;
  }
};

watch(() => [form.value.apiKey, form.value.apiBase], scheduleModels);

// Real logos where the icon sets have them; a plain symbol otherwise.
const PROVIDER_ICONS = {
  openrouter: 'i-lucide-network',
  openai: 'i-ri-openai-fill',
  anthropic: 'i-ri-claude-fill',
  gemini: 'i-ri-gemini-fill',
  groq: 'i-lucide-zap',
  deepseek: 'i-ri-deepseek-fill',
  mistral: 'i-logos-mistral-ai-icon',
  xai: 'i-ri-twitter-x-fill',
  custom: 'i-lucide-server',
};
const providerIcon = id => PROVIDER_ICONS[id] || 'i-lucide-server';
</script>

<template>
  <StepCard
    :number="1"
    :done="provider.configured"
    :title="t('AI_AGENT.PROVIDER.TITLE')"
    :description="t('AI_AGENT.PROVIDER.DESCRIPTION')"
  >
    <div
      v-if="!showForm"
      class="flex flex-wrap items-center justify-between gap-3 px-4 py-3 rounded-lg bg-n-teal-2 outline outline-1 -outline-offset-1 outline-n-teal-5"
    >
      <span class="flex flex-col gap-0.5 min-w-0">
        <span
          class="flex items-center gap-2 text-sm font-medium text-n-teal-11"
        >
          <span class="i-lucide-shield-check size-4" />
          {{ t('AI_AGENT.PROVIDER.CONNECTED', { name: savedName }) }}
        </span>
        <span class="text-xs truncate text-n-slate-11">
          {{
            t('AI_AGENT.PROVIDER.CONNECTED_DETAIL', {
              model: provider.model,
              key: provider.keyHint,
            })
          }}
        </span>
      </span>
      <Button
        xs
        faded
        slate
        icon="i-lucide-settings-2"
        :label="t('AI_AGENT.PROVIDER.CHANGE')"
        @click="startEditing"
      />
    </div>

    <form v-else class="flex flex-col gap-4" @submit.prevent="save">
      <div class="flex flex-col gap-2">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('AI_AGENT.PROVIDER.WHICH') }}
        </span>
        <div
          class="grid gap-2 sm:grid-cols-2"
          role="radiogroup"
          :aria-label="t('AI_AGENT.PROVIDER.WHICH')"
        >
          <button
            v-for="item in featured"
            :key="item.id"
            type="button"
            role="radio"
            :aria-checked="form.provider === item.id"
            class="flex items-start gap-3 p-3 transition-colors text-start rounded-lg outline outline-1 -outline-offset-1"
            :class="
              form.provider === item.id
                ? 'outline-n-brand bg-n-brand/5'
                : 'outline-n-weak hover:outline-n-slate-6'
            "
            @click="choose(item.id)"
          >
            <span
              class="flex items-center justify-center rounded-lg size-8 shrink-0 bg-n-solid-1 outline outline-1 -outline-offset-1 outline-n-weak text-n-slate-12"
              aria-hidden="true"
            >
              <span :class="providerIcon(item.id)" class="size-[18px]" />
            </span>
            <span class="flex flex-col min-w-0 gap-0.5">
              <span
                class="flex items-center gap-1.5 text-sm font-medium text-n-slate-12"
              >
                {{ item.name }}
                <span
                  v-if="item.id === 'openrouter'"
                  class="px-1.5 py-px text-[10px] font-semibold uppercase rounded bg-n-teal-3 text-n-teal-11"
                >
                  {{ t('AI_AGENT.PROVIDER.RECOMMENDED') }}
                </span>
              </span>
              <span class="text-xs text-n-slate-11">
                {{ t(`AI_AGENT.PROVIDER.HINTS.${item.id.toUpperCase()}`) }}
              </span>
            </span>
          </button>
        </div>
        <div class="flex flex-wrap gap-1.5">
          <button
            v-for="item in others"
            :key="item.id"
            type="button"
            role="radio"
            :aria-checked="form.provider === item.id"
            class="inline-flex items-center gap-1.5 h-7 px-2.5 text-xs font-medium rounded-full transition-colors"
            :class="
              form.provider === item.id
                ? 'bg-n-slate-12 text-n-slate-1'
                : 'bg-n-alpha-1 text-n-slate-11 hover:bg-n-alpha-2'
            "
            @click="choose(item.id)"
          >
            <span
              :class="providerIcon(item.id)"
              class="size-3.5"
              aria-hidden="true"
            />
            {{ item.name }}
          </button>
        </div>
      </div>

      <Input
        v-if="isCustom"
        v-model="form.apiBase"
        :label="t('AI_AGENT.PROVIDER.ADDRESS')"
        placeholder="https://api.exemplo.com/v1"
        :message="t('AI_AGENT.PROVIDER.ADDRESS_HINT')"
      />

      <div class="flex flex-col gap-1">
        <Input
          v-model="form.apiKey"
          type="password"
          autocomplete="off"
          :label="t('AI_AGENT.PROVIDER.KEY', { name: current?.name || '' })"
          :placeholder="
            keepsSavedKey
              ? t('AI_AGENT.PROVIDER.KEY_KEEP', { key: provider.keyHint })
              : t('AI_AGENT.PROVIDER.KEY_PLACEHOLDER')
          "
        />
        <a
          v-if="current?.keysUrl"
          :href="current.keysUrl"
          target="_blank"
          rel="noopener noreferrer"
          class="flex items-center gap-1 text-xs font-medium text-n-blue-11 w-fit"
        >
          <span class="i-lucide-external-link size-3.5" />
          {{ t('AI_AGENT.PROVIDER.WHERE_KEY', { name: current.name }) }}
        </a>
      </div>

      <AutocompleteInput
        v-model="form.model"
        :suggestions="modelSuggestions"
        :label="t('AI_AGENT.PROVIDER.MODEL')"
        :placeholder="
          current?.defaultModel || t('AI_AGENT.PROVIDER.MODEL_PLACEHOLDER')
        "
        :loading="modelsState === 'loading'"
        :message="modelMessage"
        :max-results="12"
      />

      <div class="flex flex-wrap items-center gap-2">
        <Button
          type="submit"
          :label="t('AI_AGENT.PROVIDER.SAVE')"
          :is-loading="saving"
          :disabled="!canSave"
        />
        <Button
          v-if="provider.configured"
          type="button"
          ghost
          slate
          :label="t('AI_AGENT.PROVIDER.CANCEL')"
          @click="editing = false"
        />
      </div>
      <p class="mb-0 text-xs text-n-slate-10">
        {{ t('AI_AGENT.PROVIDER.PRIVACY') }}
      </p>
    </form>
  </StepCard>
</template>
