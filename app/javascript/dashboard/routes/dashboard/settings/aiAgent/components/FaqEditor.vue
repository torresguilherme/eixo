<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import AutocompleteInput from 'dashboard/components-next/autocomplete/AutocompleteInput.vue';
import { suggestionList } from 'dashboard/helper/suggestions';
import { FAQ_LIMIT } from '../aiAgentDefaults';

const faq = defineModel({ type: Array, default: () => [] });
const { t } = useI18n();

const suggestions = computed(() =>
  suggestionList(
    t,
    'AI_AGENT.FAQ.SUGGESTIONS',
    faq.value.map(item => item.question)
  )
);

const update = (index, key, value) => {
  faq.value = faq.value.map((item, i) =>
    i === index ? { ...item, [key]: value } : item
  );
};
const add = () => {
  faq.value = [...faq.value, { question: '', answer: '' }];
};
const remove = index => {
  faq.value = faq.value.filter((_, i) => i !== index);
};
</script>

<template>
  <div class="flex flex-col gap-2">
    <div class="flex flex-col gap-0.5">
      <span class="text-sm font-medium text-n-slate-12">
        {{ t('AI_AGENT.FAQ.TITLE') }}
      </span>
      <span class="text-xs text-n-slate-11">{{ t('AI_AGENT.FAQ.HELP') }}</span>
    </div>
    <p
      v-if="!faq.length"
      class="px-3 py-4 m-0 text-xs text-center rounded-lg bg-n-alpha-1 text-n-slate-10"
    >
      {{ t('AI_AGENT.FAQ.EMPTY') }}
    </p>
    <div
      v-for="(item, index) in faq"
      :key="index"
      data-test="ai-agent-faq"
      class="flex flex-col gap-2 p-3 rounded-lg outline outline-1 -outline-offset-1 outline-n-weak"
    >
      <div class="flex items-start gap-2">
        <AutocompleteInput
          class="flex-1"
          :model-value="item.question"
          :suggestions="suggestions"
          :placeholder="t('AI_AGENT.FAQ.QUESTION')"
          :maxlength="300"
          :open-on-focus="false"
          @update:model-value="value => update(index, 'question', value)"
        />
        <Button
          ghost
          slate
          sm
          icon="i-lucide-trash-2"
          :aria-label="t('AI_AGENT.FAQ.REMOVE')"
          :title="t('AI_AGENT.FAQ.REMOVE')"
          @click="remove(index)"
        />
      </div>
      <TextArea
        :model-value="item.answer"
        :placeholder="t('AI_AGENT.FAQ.ANSWER_PLACEHOLDER')"
        :max-length="1500"
        min-height="3rem"
        auto-height
        @update:model-value="value => update(index, 'answer', value)"
      />
    </div>
    <Button
      v-if="faq.length < FAQ_LIMIT"
      outline
      slate
      sm
      class="self-start"
      icon="i-lucide-plus"
      :label="t('AI_AGENT.FAQ.ADD')"
      @click="add"
    />
  </div>
</template>
