<script setup>
import Input from 'dashboard/components-next/input/Input.vue';
import Icon from 'dashboard/components-next/icon/Icon.vue';

defineProps({
  label: { type: String, required: true },
  placeholder: { type: String, required: true },
});

const search = defineModel({ type: String, default: '' });
</script>

<template>
  <div class="min-w-0">
    <Input
      v-model="search"
      type="search"
      size="sm"
      :placeholder="placeholder"
      :aria-label="label"
      :custom-input-class="['!ps-8 focus-visible:outline-2']"
    >
      <template #prefix>
        <Icon
          icon="i-lucide-search"
          class="absolute -translate-y-1/2 text-n-slate-11 size-4 top-1/2 start-2 pointer-events-none"
        />
      </template>
    </Input>
  </div>
</template>
