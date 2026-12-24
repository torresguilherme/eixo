<script setup>
import { computed, nextTick, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
import { useAlert } from 'dashboard/composables';
import { useCommercialRulesStore } from 'dashboard/stores/catalog/commercialRules';
import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import RuleForm from './RuleForm.vue';

// One condition from the words of the company to a rule: the original text, what EIXO understood
// of it read back in a sentence, and only then the button that confirms.
const props = defineProps({
  rule: { type: Object, default: null },
  products: { type: Array, default: () => [] },
  categories: { type: Array, default: () => [] },
  canEdit: { type: Boolean, default: false },
});

const emit = defineEmits(['close', 'done', 'simulate']);
const { t } = useI18n();
const store = useCommercialRulesStore();

const root = ref(null);
const current = ref(null);
const editing = ref(false);
const rejecting = ref(false);
const origin = ref(null);
const errors = ref([]);
const message = ref('');

const clear = () => {
  errors.value = [];
  message.value = '';
  rejecting.value = false;
};

const loadHistory = async id => {
  try {
    const rule = await store.show(id);
    if (current.value?.id === id && !editing.value) current.value = rule;
  } catch {
    // The condition itself is on the screen; only its history is missing.
  }
};

watch(
  () => props.rule,
  (rule, before) => {
    clear();
    origin.value = null;
    current.value = rule;
    // Nothing to read back while something is missing.
    editing.value = props.canEdit && !rule?.sentence;
    if (rule) loadHistory(rule.id);
    // The button that was pressed is gone: keyboards and screen readers go to the new one.
    if (before) nextTick(() => root.value?.focus());
  },
  { immediate: true }
);

const source = computed(() => (current.value || origin.value)?.source || {});
const sourceTitle = computed(() => {
  const { type, title, page, sheet } = source.value;
  if (type === 'profile' || type === 'instructions')
    return t('CATALOG.RULES.SOURCE.AGENT');
  if (type === 'faq') return t('CATALOG.RULES.SOURCE.FAQ', { title });
  if (page) return t('CATALOG.RULES.SOURCE.PAGE', { title, page });
  if (sheet) return t('CATALOG.RULES.SOURCE.SHEET', { title, sheet });
  return title;
});

const status = computed(() => current.value?.status);
const isWorking = computed(() =>
  ['suggested', 'draft', 'confirmed'].includes(status.value)
);
const date = value =>
  value
    ? new Date(value).toLocaleString(interfaceLocale(), {
        dateStyle: 'short',
        timeStyle: 'short',
      })
    : '';

const fail = error => {
  errors.value = error.errors || [];
  message.value = error.message || t('CATALOG.RULES.SAVE_ERROR');
};
const act = async (action, success) => {
  clear();
  try {
    const result = await action();
    useAlert(success);
    return { result };
  } catch (error) {
    fail(error);
    return null;
  }
};

const save = async content => {
  const outcome = await act(
    () =>
      store.save({
        ...content,
        id: current.value?.id,
        lockVersion: current.value?.lockVersion,
        fromRuleId: origin.value?.id,
      }),
    t('CATALOG.RULES.SAVED')
  );
  if (!outcome) return;
  origin.value = null;
  current.value = outcome.result;
  editing.value = false;
};
const cancelEdit = () => {
  clear();
  if (origin.value) {
    current.value = origin.value;
    origin.value = null;
  } else if (!current.value?.sentence) {
    emit('close');
    return;
  }
  editing.value = !current.value?.sentence;
};
const finish = async (action, success) => {
  const outcome = await act(action, success);
  // As it was when opened: a suggestion that was edited first is still one reviewed.
  if (outcome) emit('done', props.rule);
};
const confirm = () =>
  finish(() => store.confirm(current.value), t('CATALOG.RULES.CONFIRMED'));
const reject = reason =>
  finish(
    () => store.reject(current.value, reason),
    t('CATALOG.RULES.REJECTED')
  );
const disable = () =>
  finish(() => store.disable(current.value), t('CATALOG.RULES.DISABLED'));

const another = () => {
  clear();
  origin.value = current.value;
  current.value = null;
  editing.value = true;
};
</script>

<template>
  <div
    ref="root"
    tabindex="-1"
    class="flex flex-col gap-6 outline-none"
    :aria-label="current?.name"
  >
    <section v-if="source.text">
      <h4 class="m-0 text-sm font-medium text-n-slate-12">
        {{ t('CATALOG.RULES.REVIEW.ORIGINAL') }}
      </h4>
      <blockquote
        class="px-3 py-2 m-0 mt-2 overflow-y-auto text-sm break-words whitespace-pre-line border rounded-lg max-h-48 border-n-weak bg-n-alpha-1 text-n-slate-12"
        tabindex="0"
        :aria-label="t('CATALOG.RULES.REVIEW.ORIGINAL')"
      >
        {{ source.text }}
      </blockquote>
      <p class="m-0 mt-1 text-sm text-n-slate-11">{{ sourceTitle }}</p>
      <p v-if="current?.sourceChanged" class="m-0 mt-2 text-sm text-n-amber-11">
        {{ t('CATALOG.RULES.REVIEW.SOURCE_CHANGED') }}
      </p>
      <Button
        v-if="editing && canEdit && !rejecting && status === 'suggested'"
        variant="link"
        size="sm"
        class="mt-3"
        :label="t('CATALOG.RULES.REVIEW.DISMISS')"
        @click="rejecting = true"
      />
    </section>

    <section v-if="rejecting" class="grid gap-2 pt-4 border-t border-n-weak">
      <h4 class="m-0 text-sm font-medium text-n-slate-12">
        {{ t('CATALOG.RULES.REVIEW.WHY') }}
      </h4>
      <p v-if="message" role="alert" class="m-0 text-sm text-n-ruby-11">
        {{ message }}
      </p>
      <Button
        v-for="reason in ['outdated', 'duplicate', 'not_a_rule']"
        :key="reason"
        variant="outline"
        color="slate"
        justify="start"
        :disabled="store.saving"
        :label="t(`CATALOG.RULES.REJECT.${reason.toUpperCase()}`)"
        @click="reject(reason)"
      />
      <Button
        variant="ghost"
        color="slate"
        :label="t('CATALOG.COMMON.CANCEL')"
        @click="rejecting = false"
      />
    </section>

    <RuleForm
      v-else-if="editing"
      :rule="current"
      :products="products"
      :categories="categories"
      :errors="errors"
      :message="message"
      :is-saving="store.saving"
      @submit="save"
      @cancel="cancelEdit"
    />

    <template v-else-if="current">
      <section>
        <h4 class="m-0 text-sm font-medium text-n-slate-12">
          {{
            t(
              isWorking
                ? 'CATALOG.RULES.REVIEW.UNDERSTOOD'
                : 'CATALOG.RULES.REVIEW.CONDITION'
            )
          }}
        </h4>
        <p class="m-0 mt-2 text-base leading-6 break-words text-n-slate-12">
          {{ current.sentence || t('CATALOG.RULES.INCOMPLETE') }}
        </p>
        <p
          v-if="current.publishedSentence"
          class="m-0 mt-2 text-sm text-n-slate-11"
        >
          {{
            t('CATALOG.RULES.REVIEW.IN_FORCE', {
              sentence: current.publishedSentence,
            })
          }}
        </p>
        <p
          v-if="current.inactiveProducts?.length"
          class="m-0 mt-2 text-sm text-n-amber-11"
        >
          {{
            t('CATALOG.RULES.REVIEW.INACTIVE', {
              names: current.inactiveProducts.join(', '),
            })
          }}
        </p>
        <p
          v-if="current.clashes?.length"
          class="m-0 mt-2 text-sm text-n-ruby-11"
        >
          {{
            t('CATALOG.RULES.REVIEW.CLASHES', {
              names: current.clashes.join(', '),
            })
          }}
        </p>
        <Button
          v-if="current.sentence && status !== 'suggested'"
          variant="link"
          size="sm"
          class="mt-3"
          :label="t('CATALOG.RULES.REVIEW.TRY')"
          @click="emit('simulate', current)"
        />
      </section>

      <p v-if="message" role="alert" class="m-0 text-sm text-n-ruby-11">
        {{ message }}
      </p>

      <div
        v-if="canEdit"
        class="flex flex-wrap gap-2 pt-4 border-t border-n-weak"
      >
        <Button
          v-if="['suggested', 'draft'].includes(status) && current.sentence"
          color="blue"
          :is-loading="store.saving"
          :label="t('CATALOG.RULES.REVIEW.CONFIRM')"
          @click="confirm"
        />
        <Button
          variant="outline"
          color="slate"
          :disabled="store.saving"
          :label="t('CATALOG.RULES.REVIEW.EDIT')"
          @click="editing = true"
        />
        <Button
          v-if="status === 'suggested'"
          variant="ghost"
          color="slate"
          :label="t('CATALOG.RULES.REVIEW.DISMISS')"
          @click="rejecting = true"
        />
        <ConfirmButton
          v-else-if="isWorking"
          variant="ghost"
          color="slate"
          :label="t('CATALOG.RULES.REVIEW.DISCARD')"
          :confirm-label="t('CATALOG.RULES.REVIEW.DISCARD_CONFIRM')"
          @click="reject()"
        />
        <ConfirmButton
          v-else-if="status === 'published'"
          variant="ghost"
          color="slate"
          :label="t('CATALOG.RULES.REVIEW.DISABLE')"
          :confirm-label="t('CATALOG.RULES.REVIEW.DISABLE_CONFIRM')"
          @click="disable"
        />
        <Button
          v-if="source.text"
          variant="ghost"
          color="slate"
          :label="t('CATALOG.RULES.REVIEW.ANOTHER')"
          @click="another"
        />
      </div>

      <details v-if="current.history?.length" class="text-sm text-n-slate-11">
        <summary class="cursor-pointer text-n-slate-12">
          {{ t('CATALOG.RULES.REVIEW.HISTORY') }}
        </summary>
        <ol class="grid gap-4 p-0 m-0 mt-3 list-none">
          <li v-for="entry in current.history" :key="entry.number">
            <p class="m-0 text-n-slate-12">
              {{ t('CATALOG.RULES.REVIEW.VERSION', { number: entry.number }) }}
              · {{ t(`CATALOG.RULES.STATE.${entry.status.toUpperCase()}`) }}
            </p>
            <p v-if="entry.sentence" class="m-0 break-words">
              {{ entry.sentence }}
            </p>
            <template
              v-for="step in ['created', 'confirmed', 'published', 'closed']"
              :key="step"
            >
              <p v-if="entry[`${step}At`]" class="m-0">
                {{ t(`CATALOG.RULES.STEPS.${step.toUpperCase()}`) }}
                {{
                  [date(entry[`${step}At`]), entry[`${step}By`]]
                    .filter(Boolean)
                    .join(', ')
                }}
              </p>
            </template>
          </li>
        </ol>
      </details>
    </template>
  </div>
</template>
