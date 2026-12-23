<script setup>
import { computed, getCurrentInstance, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useLocale } from 'shared/composables/useLocale';
import {
  formatMinorUnits,
  fractionDigitsFor,
  parseMoneyText,
  toDecimalString,
  toMinorUnits,
} from 'dashboard/helper/money';

const props = defineProps({
  label: { type: String, default: '' },
  // Shown when empty; defaults to the formatted zero ("R$ 0,00").
  placeholder: { type: String, default: '' },
  currency: { type: String, default: 'BRL' },
  // BCP 47 locale; defaults to the interface language.
  locale: { type: String, default: '' },
  id: { type: String, default: '' },
  message: { type: String, default: '' },
  messageType: {
    type: String,
    default: 'info',
    validator: value => ['info', 'error', 'success'].includes(value),
  },
  disabled: { type: Boolean, default: false },
  allowNegative: { type: Boolean, default: false },
  size: {
    type: String,
    default: 'md',
    validator: value => ['sm', 'md'].includes(value),
  },
  // Largest absolute value, in whole currency units. decimal(14,2) columns hold 12 digits.
  max: { type: Number, default: 999_999_999_999 },
});

const emit = defineEmits(['blur', 'focus', 'enter']);

// The one money field of the app. Typing fills from the cents up, like a card machine:
// 1 → R$ 0,01, 12 → R$ 0,12, 123456 → R$ 1.234,56. Pasting reads the amount as written
// ("1500", "1500,5", "1.500,50", "1,500.50", "R$ 1.500,00"). The value is kept as whole
// minor units while editing and handed out as the decimal string the API stores
// ("1500.50"), so no float ever touches it. The format follows the person's language and
// the record's currency.
defineOptions({ inheritAttrs: false });

// '' for empty, otherwise the canonical decimal string. Numbers coming in are accepted.
const model = defineModel({ type: [String, Number], default: '' });

const { resolvedLocale } = useLocale();
const activeLocale = computed(() => props.locale || resolvedLocale.value);
const digits = computed(() =>
  fractionDigitsFor(props.currency, activeLocale.value)
);

const { uid } = getCurrentInstance();
const inputId = computed(() => props.id || `money-${uid}`);
const messageId = computed(() => `${inputId.value}-message`);
const inputRef = ref(null);

const minor = computed(() => toMinorUnits(model.value, digits.value));
// The whole-unit limit plus its full cents: 999999999999 allows 999.999.999.999,99.
const maxMinor = computed(() => (props.max + 1) * 10 ** digits.value - 1);

const display = computed(() =>
  formatMinorUnits(minor.value, {
    locale: activeLocale.value,
    currency: props.currency,
    fractionDigits: digits.value,
  })
);
const zeroPlaceholder = computed(() =>
  formatMinorUnits(0, {
    locale: activeLocale.value,
    currency: props.currency,
    fractionDigits: digits.value,
  })
);

// People used to typing "1500" for R$ 1.500,00 get R$ 15,00 here. While the amount is still
// that small, the focused field shows how the filling works.
const HINT_BELOW_UNITS = 100;
const { t } = useI18n();
const isFocused = ref(false);
const hintId = computed(() => `${inputId.value}-hint`);
const showHint = computed(
  () =>
    isFocused.value &&
    !props.message &&
    props.size === 'md' &&
    digits.value > 0 &&
    Math.abs(minor.value ?? 0) < HINT_BELOW_UNITS * 10 ** digits.value
);
const hint = computed(() =>
  t('COMMON.MONEY_HINT', {
    typed: String(1500 * 10 ** digits.value),
    amount: formatMinorUnits(1500 * 10 ** digits.value, {
      locale: activeLocale.value,
      currency: props.currency,
      fractionDigits: digits.value,
    }),
  })
);
const describedBy = computed(() => {
  if (props.message) return messageId.value;
  return showHint.value ? hintId.value : undefined;
});

const keepCaretAtEnd = () => {
  const el = inputRef.value;
  if (!el || document.activeElement !== el) return;
  requestAnimationFrame(() => {
    const end = el.value.length;
    el.setSelectionRange(end, end);
  });
};

const commit = next => {
  if (next === null) {
    model.value = '';
  } else {
    const bounded = Math.max(-maxMinor.value, Math.min(maxMinor.value, next));
    const signed = props.allowNegative ? bounded : Math.abs(bounded);
    model.value = toDecimalString(signed, digits.value);
  }
  // Re-render even when the model did not change (e.g. a letter was refused).
  if (inputRef.value) inputRef.value.value = display.value;
  keepCaretAtEnd();
};

const allSelected = el =>
  el.selectionStart === 0 &&
  el.selectionEnd === el.value.length &&
  el.value.length > 0;

const appendDigits = text => {
  const base = allSelected(inputRef.value) ? 0 : Math.abs(minor.value ?? 0);
  const sign = (minor.value ?? 0) < 0 ? -1 : 1;
  const next = text
    .split('')
    .reduce((acc, char) => acc * 10 + Number(char), base);
  if (next > maxMinor.value) return commit(minor.value);
  return commit(sign * next);
};

const pasteText = text => {
  const parsed = parseMoneyText(text, {
    locale: activeLocale.value,
    fractionDigits: digits.value,
  });
  commit(parsed === null ? minor.value : parsed);
};

// Every edit goes through here and the browser's own edit is cancelled, so the field always
// shows the formatted amount.
const onBeforeInput = event => {
  const el = event.target;
  const type = event.inputType || '';
  const data = event.data ?? event.dataTransfer?.getData('text/plain') ?? '';

  if (type.startsWith('delete')) {
    event.preventDefault();
    if (allSelected(el) || type === 'deleteByCut') return commit(null);
    // Backspace drops the last digit; the last one empties the field.
    const value = Math.trunc((minor.value ?? 0) / 10);
    return commit(value === 0 ? null : value);
  }
  if (
    type === 'insertFromPaste' ||
    type === 'insertFromDrop' ||
    type === 'insertReplacementText'
  ) {
    event.preventDefault();
    return pasteText(data);
  }
  if (type === 'insertText' || type === 'insertCompositionText') {
    if (type === 'insertCompositionText' && !event.cancelable) return undefined;
    event.preventDefault();
    if (data === '-' && props.allowNegative) return commit(-(minor.value ?? 0));
    if (/^\d+$/.test(data)) return appendDigits(data);
    // Autofill or a keyboard that sends the whole amount at once.
    if (/\d/.test(data) && data.length > 1) return pasteText(data);
    return commit(minor.value);
  }
  return undefined;
};

// Fallback for keyboards whose composition cannot be cancelled: read the digits back as
// cents, which is what the field shows anyway.
const onInput = event => {
  const onlyDigits = event.target.value.replace(/\D/g, '');
  if (!onlyDigits) return commit(null);
  const value = Number(onlyDigits.slice(-15));
  return commit((minor.value ?? 0) < 0 ? -value : value);
};

const onPaste = event => {
  event.preventDefault();
  pasteText(event.clipboardData?.getData('text/plain') || '');
};

const onFocus = event => {
  isFocused.value = true;
  keepCaretAtEnd();
  emit('focus', event);
};

const onBlur = event => {
  isFocused.value = false;
  emit('blur', event);
};

watch(display, value => {
  if (inputRef.value && inputRef.value.value !== value)
    inputRef.value.value = value;
});

const outlineClass = computed(() =>
  props.messageType === 'error'
    ? 'outline-n-ruby-8 hover:outline-n-ruby-9 focus-visible:outline-2'
    : 'outline-n-weak hover:outline-n-slate-6 focus:outline-n-brand'
);
const messageClass = computed(() => {
  if (props.messageType === 'error') return 'text-n-ruby-11';
  if (props.messageType === 'success') return 'text-n-teal-10';
  return 'text-n-slate-11';
});

defineExpose({ focus: () => inputRef.value?.focus() });
</script>

<template>
  <div class="relative flex flex-col min-w-0 gap-1">
    <label
      v-if="label"
      :for="inputId"
      class="mb-0.5 text-heading-3 text-n-slate-12"
    >
      {{ label }}
    </label>
    <div class="relative">
      <input
        :id="inputId"
        ref="inputRef"
        v-bind="$attrs"
        type="text"
        inputmode="numeric"
        autocomplete="off"
        :value="display"
        :placeholder="placeholder || zeroPlaceholder"
        :disabled="disabled"
        :aria-invalid="messageType === 'error' ? 'true' : undefined"
        :aria-describedby="describedBy"
        data-money-input
        class="block w-full reset-base text-sm !mb-0 outline outline-1 border-none border-0 outline-offset-[-1px] rounded-lg bg-n-alpha-black2 text-end tabular-nums placeholder:text-n-slate-10 disabled:cursor-not-allowed disabled:opacity-50 text-n-slate-12 transition-[outline-color,background-color] duration-150 ease-out"
        :class="[
          outlineClass,
          size === 'sm' ? 'h-8 !px-3 !py-2' : 'h-10 !px-3 !py-2.5',
        ]"
        @beforeinput="onBeforeInput"
        @input="onInput"
        @paste="onPaste"
        @focus="onFocus"
        @click="keepCaretAtEnd"
        @blur="onBlur"
        @keyup.enter="emit('enter', $event)"
      />
      <p
        v-if="showHint"
        :id="hintId"
        class="absolute mb-1.5 max-w-[75%] truncate bottom-full end-0 text-label-small text-n-slate-11 pointer-events-none"
      >
        {{ hint }}
      </p>
    </div>
    <p
      v-if="message"
      :id="messageId"
      class="min-w-0 mt-1 mb-0 break-words text-label-small"
      :class="messageClass"
    >
      {{ message }}
    </p>
  </div>
</template>
