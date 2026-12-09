<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Input from 'dashboard/components-next/input/Input.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Button from 'dashboard/components-next/button/Button.vue';

// The editor for a bot message step (`message`) or a question step (`ask`). A message just
// sends content; an ask sends content and captures the answer, so it also picks where the
// value is stored. Interactive content (buttons/options) needs at least one item.
const props = defineProps({
  isAsk: { type: Boolean, default: false },
});

const step = defineModel({ type: Object, required: true });

const { t } = useI18n();

// The step editor's own ask-ness decides the question wording and whether the capture target
// is shown; the step's own kind is the source of truth, but the prop keeps this component
// usable on its own.
const isQuestion = computed(() => props.isAsk);

const contentTypes = computed(() => [
  {
    value: 'text',
    label: t('CRM.AUTOMATIONS.MESSAGE.CONTENT_TYPE_TEXT'),
  },
  {
    value: 'input_select',
    label: t('CRM.AUTOMATIONS.MESSAGE.CONTENT_TYPE_BUTTONS'),
  },
]);

const targetScopes = computed(() => [
  { value: 'variable', label: t('CRM.AUTOMATIONS.MESSAGE.TARGET_VARIABLE') },
  { value: 'contact', label: t('CRM.AUTOMATIONS.MESSAGE.TARGET_CONTACT') },
  { value: 'deal', label: t('CRM.AUTOMATIONS.MESSAGE.TARGET_DEAL') },
]);

const payload = computed(() => step.value.payload);

const update = changes => {
  step.value = { ...step.value, payload: { ...payload.value, ...changes } };
};

const isInteractive = computed(
  () => payload.value.content_type === 'input_select'
);

const items = computed(() => payload.value.items || []);

const addItem = () =>
  update({ items: [...items.value, { title: '', value: '', uri: '' }] });

const removeItem = index =>
  update({ items: items.value.filter((_, i) => i !== index) });

const updateItem = (index, field, value) => {
  const next = items.value.map((item, i) =>
    i === index ? { ...item, [field]: value } : item
  );
  update({ items: next });
};

const target = computed(() => payload.value.target || { scope: 'variable' });

const updateTarget = changes => {
  update({ target: { ...target.value, ...changes } });
};

// The answer validation an ask may enforce. A message-only step never validates.
const validation = computed(() => payload.value.validation || { type: 'none' });

const updateValidation = changes => {
  update({ validation: { ...validation.value, ...changes } });
};

const validationTypes = computed(() => [
  { value: 'none', label: t('CRM.AUTOMATIONS.MESSAGE.VALIDATION_NONE') },
  { value: 'email', label: t('CRM.AUTOMATIONS.MESSAGE.VALIDATION_EMAIL') },
  { value: 'phone', label: t('CRM.AUTOMATIONS.MESSAGE.VALIDATION_PHONE') },
  { value: 'regex', label: t('CRM.AUTOMATIONS.MESSAGE.VALIDATION_REGEX') },
  { value: 'range', label: t('CRM.AUTOMATIONS.MESSAGE.VALIDATION_RANGE') },
]);
</script>

<template>
  <div class="flex flex-col gap-2">
    <TextArea
      :model-value="payload.content"
      :label="
        isQuestion
          ? $t('CRM.AUTOMATIONS.MESSAGE.QUESTION')
          : $t('CRM.AUTOMATIONS.MESSAGE.CONTENT')
      "
      :placeholder="$t('CRM.AUTOMATIONS.MESSAGE.CONTENT_PLACEHOLDER')"
      :rows="2"
      @update:model-value="update({ content: $event })"
    />

    <p class="mb-0 text-xs text-n-slate-11">
      {{ $t('CRM.AUTOMATIONS.MESSAGE.PLACEHOLDER_HINT') }}
    </p>

    <div class="flex flex-col gap-1">
      <label class="text-xs font-medium text-n-slate-11">
        {{ $t('CRM.AUTOMATIONS.MESSAGE.TYPE') }}
      </label>
      <Select
        :model-value="payload.content_type"
        :options="contentTypes"
        @update:model-value="update({ content_type: $event })"
      />
    </div>

    <div v-if="isInteractive" class="flex flex-col gap-2">
      <p class="mb-0 text-xs text-n-slate-11">
        {{ $t('CRM.AUTOMATIONS.MESSAGE.ITEM_URL_HINT') }}
      </p>
      <div
        v-for="(item, index) in items"
        :key="index"
        class="flex flex-col gap-2"
      >
        <div class="flex items-end gap-2">
          <Input
            :model-value="item.title"
            :label="index === 0 ? $t('CRM.AUTOMATIONS.MESSAGE.ITEM_TITLE') : ''"
            :placeholder="$t('CRM.AUTOMATIONS.MESSAGE.ITEM_TITLE')"
            class="flex-1"
            @update:model-value="updateItem(index, 'title', $event)"
          />
          <Input
            :model-value="item.value"
            :label="index === 0 ? $t('CRM.AUTOMATIONS.MESSAGE.ITEM_VALUE') : ''"
            :placeholder="$t('CRM.AUTOMATIONS.MESSAGE.ITEM_VALUE')"
            class="flex-1"
            @update:model-value="updateItem(index, 'value', $event)"
          />
          <Button
            icon="i-lucide-trash-2"
            ruby
            xs
            faded
            :aria-label="$t('CRM.AUTOMATIONS.STEPS.REMOVE')"
            @click="removeItem(index)"
          />
        </div>
        <Input
          :model-value="item.uri"
          :label="index === 0 ? $t('CRM.AUTOMATIONS.MESSAGE.ITEM_URL') : ''"
          :placeholder="$t('CRM.AUTOMATIONS.MESSAGE.ITEM_URL_PLACEHOLDER')"
          @update:model-value="updateItem(index, 'uri', $event)"
        />
      </div>
      <Button
        icon="i-lucide-plus"
        slate
        xs
        faded
        :label="$t('CRM.AUTOMATIONS.MESSAGE.ADD_ITEM')"
        @click="addItem"
      />
    </div>

    <div v-if="isQuestion" class="flex flex-col gap-2">
      <p class="mb-0 text-xs text-n-slate-11">
        {{ $t('CRM.AUTOMATIONS.MESSAGE.TARGET_HINT') }}
      </p>
      <div class="flex flex-wrap items-end gap-2">
        <div class="flex flex-col w-48 gap-1">
          <label class="text-xs font-medium text-n-slate-11">
            {{ $t('CRM.AUTOMATIONS.MESSAGE.TARGET') }}
          </label>
          <Select
            :model-value="target.scope"
            :options="targetScopes"
            @update:model-value="updateTarget({ scope: $event })"
          />
        </div>
        <Input
          v-if="target.scope === 'variable'"
          :model-value="target.name"
          :label="$t('CRM.AUTOMATIONS.MESSAGE.TARGET_NAME')"
          :placeholder="$t('CRM.AUTOMATIONS.MESSAGE.TARGET_NAME_PLACEHOLDER')"
          class="flex-1 min-w-48"
          @update:model-value="updateTarget({ name: $event })"
        />
        <Input
          v-else
          :model-value="target.key"
          :label="$t('CRM.AUTOMATIONS.MESSAGE.TARGET_KEY')"
          :placeholder="$t('CRM.AUTOMATIONS.MESSAGE.TARGET_KEY_PLACEHOLDER')"
          class="flex-1 min-w-48"
          @update:model-value="updateTarget({ key: $event })"
        />
      </div>

      <div class="flex flex-col w-48 gap-1">
        <label class="text-xs font-medium text-n-slate-11">
          {{ $t('CRM.AUTOMATIONS.MESSAGE.VALIDATION') }}
        </label>
        <Select
          :model-value="validation.type"
          :options="validationTypes"
          @update:model-value="updateValidation({ type: $event })"
        />
      </div>

      <div v-if="validation.type === 'regex'" class="flex flex-col gap-1">
        <Input
          :model-value="validation.pattern"
          :label="$t('CRM.AUTOMATIONS.MESSAGE.VALIDATION_PATTERN')"
          :placeholder="
            $t('CRM.AUTOMATIONS.MESSAGE.VALIDATION_PATTERN_PLACEHOLDER')
          "
          @update:model-value="updateValidation({ pattern: $event })"
        />
      </div>

      <div v-if="validation.type === 'range'" class="flex items-end gap-2">
        <Input
          :model-value="validation.min"
          :label="$t('CRM.AUTOMATIONS.MESSAGE.VALIDATION_MIN')"
          type="number"
          class="w-28"
          @update:model-value="updateValidation({ min: $event })"
        />
        <Input
          :model-value="validation.max"
          :label="$t('CRM.AUTOMATIONS.MESSAGE.VALIDATION_MAX')"
          type="number"
          class="w-28"
          @update:model-value="updateValidation({ max: $event })"
        />
      </div>

      <div v-if="validation.type && validation.type !== 'none'">
        <Input
          :model-value="validation.message"
          :label="$t('CRM.AUTOMATIONS.MESSAGE.VALIDATION_MESSAGE')"
          :placeholder="
            $t('CRM.AUTOMATIONS.MESSAGE.VALIDATION_MESSAGE_PLACEHOLDER')
          "
          @update:model-value="updateValidation({ message: $event })"
        />
      </div>
    </div>
  </div>
</template>
