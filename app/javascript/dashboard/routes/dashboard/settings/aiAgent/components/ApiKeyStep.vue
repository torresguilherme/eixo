<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import Input from 'dashboard/components-next/input/Input.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import StepCard from './StepCard.vue';

const props = defineProps({
  configured: { type: Boolean, default: false },
  saveKey: { type: Function, required: true },
});

const OPENAI_KEYS_URL = 'https://platform.openai.com/api-keys';

const { t } = useI18n();
const apiKey = ref('');
const saving = ref(false);
const editing = ref(false);
const showHelp = ref(false);

const save = async () => {
  if (!apiKey.value.trim()) return;
  saving.value = true;
  try {
    await props.saveKey(apiKey.value.trim());
    apiKey.value = '';
    editing.value = false;
    useAlert(t('AI_AGENT.KEY.SAVED'));
  } catch (error) {
    useAlert(error.message || t('AI_AGENT.KEY.INVALID'));
  } finally {
    saving.value = false;
  }
};
</script>

<template>
  <StepCard
    :number="1"
    :done="configured"
    :title="t('AI_AGENT.KEY.TITLE')"
    :description="t('AI_AGENT.KEY.DESCRIPTION')"
  >
    <div
      v-if="configured && !editing"
      class="flex flex-wrap items-center justify-between gap-3 px-4 py-3 rounded-lg bg-n-teal-2"
    >
      <span class="flex items-center gap-2 text-sm text-n-teal-11">
        <span class="i-lucide-shield-check size-4" />
        {{ t('AI_AGENT.KEY.CONFIGURED') }}
      </span>
      <Button
        xs
        ghost
        slate
        :label="t('AI_AGENT.KEY.CHANGE')"
        @click="editing = true"
      />
    </div>
    <template v-else>
      <form class="flex flex-wrap items-end gap-2" @submit.prevent="save">
        <Input
          v-model="apiKey"
          type="password"
          class="flex-1 min-w-[16rem]"
          :label="t('AI_AGENT.KEY.LABEL')"
          :placeholder="t('AI_AGENT.KEY.PLACEHOLDER')"
        />
        <Button
          type="submit"
          :label="t('AI_AGENT.KEY.SAVE')"
          :is-loading="saving"
          :disabled="!apiKey.trim()"
        />
      </form>
      <button
        type="button"
        class="flex items-center gap-1 text-sm font-medium text-n-blue-11 w-fit"
        @click="showHelp = !showHelp"
      >
        <span class="i-lucide-circle-help size-4" />
        {{ t('AI_AGENT.KEY.HOW_TITLE') }}
      </button>
      <ol
        v-if="showHelp"
        class="flex flex-col gap-2 p-4 m-0 text-sm list-decimal list-inside rounded-lg bg-n-alpha-1 text-n-slate-11"
      >
        <li>
          {{ t('AI_AGENT.KEY.HOW_1') }}
          <a
            :href="OPENAI_KEYS_URL"
            target="_blank"
            rel="noopener noreferrer"
            class="font-medium text-n-blue-11"
          >
            {{ OPENAI_KEYS_URL.replace('https://', '') }}
          </a>
        </li>
        <li>{{ t('AI_AGENT.KEY.HOW_2') }}</li>
        <li>{{ t('AI_AGENT.KEY.HOW_3') }}</li>
        <li>{{ t('AI_AGENT.KEY.HOW_4') }}</li>
      </ol>
      <p class="text-xs text-n-slate-10">{{ t('AI_AGENT.KEY.PRIVACY') }}</p>
    </template>
  </StepCard>
</template>
