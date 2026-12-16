<script setup>
import { computed, nextTick, onMounted, ref, useId, watch } from 'vue';

// A text field that suggests as you type. The value stays free text (pick a
// suggestion or keep what you wrote), unlike a select. Arrow keys move through
// the suggestions, Enter picks, Esc closes.
const props = defineProps({
  modelValue: { type: String, default: '' },
  // Strings or { value, label, hint } objects.
  suggestions: { type: Array, default: () => [] },
  label: { type: String, default: '' },
  placeholder: { type: String, default: '' },
  message: { type: String, default: '' },
  messageType: { type: String, default: 'info' },
  autofocus: { type: Boolean, default: false },
  maxlength: { type: Number, default: null },
  loading: { type: Boolean, default: false },
  disabled: { type: Boolean, default: false },
  maxResults: { type: Number, default: 8 },
  // Show suggestions as soon as the field gets focus, before typing.
  openOnFocus: { type: Boolean, default: true },
});

const emit = defineEmits(['update:modelValue', 'select']);

const id = useId();
const inputRef = ref(null);
const isOpen = ref(false);
const activeIndex = ref(-1);

const normalize = text =>
  String(text || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase();

const options = computed(() =>
  props.suggestions.map(item =>
    typeof item === 'string' ? { value: item, label: item } : item
  )
);

// Words can come in any order: "claude sonnet" finds "anthropic/claude-sonnet".
const matches = computed(() => {
  const words = normalize(props.modelValue)
    .split(/[\s/_-]+/)
    .filter(Boolean);
  const found = options.value.filter(option => {
    const text = normalize(
      `${option.label} ${option.value} ${option.hint || ''}`
    );
    return words.every(word => text.includes(word));
  });
  // Exact typed value doesn't need to be suggested again.
  return found
    .filter(option => option.value !== props.modelValue)
    .slice(0, props.maxResults);
});

const showList = computed(
  () =>
    isOpen.value && !props.disabled && (matches.value.length || props.loading)
);

watch(matches, () => {
  activeIndex.value = -1;
});

const update = value => {
  emit('update:modelValue', value);
  isOpen.value = true;
};

const pick = option => {
  emit('update:modelValue', option.value);
  emit('select', option);
  isOpen.value = false;
};

const onKeydown = event => {
  if (!showList.value && ['ArrowDown', 'ArrowUp'].includes(event.key)) {
    isOpen.value = true;
    return;
  }
  if (event.key === 'ArrowDown') {
    event.preventDefault();
    activeIndex.value = (activeIndex.value + 1) % matches.value.length;
  } else if (event.key === 'ArrowUp') {
    event.preventDefault();
    activeIndex.value =
      (activeIndex.value - 1 + matches.value.length) % matches.value.length;
  } else if (event.key === 'Enter' && activeIndex.value >= 0) {
    event.preventDefault();
    pick(matches.value[activeIndex.value]);
  } else if (event.key === 'Escape') {
    isOpen.value = false;
  }
};

const onFocus = () => {
  if (props.openOnFocus) isOpen.value = true;
};

// Dialogs mount their content after open, so the autofocus attribute alone
// is not enough.
onMounted(async () => {
  if (!props.autofocus) return;
  await nextTick();
  inputRef.value?.focus();
});

// Let a click on a suggestion land before the list closes.
const onBlur = () => {
  setTimeout(() => {
    isOpen.value = false;
  }, 120);
};
</script>

<template>
  <div class="relative flex flex-col gap-1">
    <label
      v-if="label"
      :for="id"
      class="mb-0.5 text-sm font-medium text-n-slate-12"
    >
      {{ label }}
    </label>
    <div class="relative">
      <input
        :id="id"
        ref="inputRef"
        :value="modelValue"
        type="text"
        role="combobox"
        autocomplete="off"
        :aria-expanded="Boolean(showList)"
        :aria-controls="`${id}-list`"
        :aria-activedescendant="
          activeIndex >= 0 ? `${id}-option-${activeIndex}` : undefined
        "
        :placeholder="placeholder"
        :disabled="disabled"
        :autofocus="autofocus"
        :maxlength="maxlength"
        class="block w-full h-10 px-3 mb-0 text-sm border-0 rounded-lg outline outline-1 -outline-offset-1 outline-n-weak bg-n-alpha-black2 text-n-slate-12 placeholder:text-n-slate-10 focus:outline-n-brand disabled:opacity-50 pe-8"
        @input="update($event.target.value)"
        @keydown="onKeydown"
        @focus="onFocus"
        @blur="onBlur"
      />
      <span
        class="absolute -translate-y-1/2 pointer-events-none end-2.5 top-1/2 size-4 text-n-slate-10"
        :class="
          loading
            ? 'i-lucide-loader-circle animate-spin'
            : 'i-lucide-chevrons-up-down'
        "
      />
    </div>
    <ul
      v-if="showList"
      :id="`${id}-list`"
      role="listbox"
      class="absolute z-50 w-full p-1 m-0 overflow-y-auto list-none border shadow-lg top-full mt-1 max-h-64 rounded-xl border-n-weak bg-n-solid-2"
    >
      <li
        v-for="(option, index) in matches"
        :id="`${id}-option-${index}`"
        :key="option.value"
        role="option"
        :aria-selected="index === activeIndex"
        class="flex items-center justify-between gap-3 px-2.5 py-1.5 text-sm rounded-lg cursor-pointer"
        :class="
          index === activeIndex
            ? 'bg-n-alpha-2 text-n-slate-12'
            : 'text-n-slate-12 hover:bg-n-alpha-1'
        "
        @mousedown.prevent="pick(option)"
        @mouseenter="activeIndex = index"
      >
        <span class="truncate">{{ option.label }}</span>
        <span v-if="option.hint" class="text-xs shrink-0 text-n-slate-10">
          {{ option.hint }}
        </span>
      </li>
    </ul>
    <p
      v-if="message"
      class="mb-0 text-xs"
      :class="messageType === 'error' ? 'text-n-ruby-11' : 'text-n-slate-11'"
    >
      {{ message }}
    </p>
  </div>
</template>
