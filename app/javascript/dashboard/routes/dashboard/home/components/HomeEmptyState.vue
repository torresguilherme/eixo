<script setup>
import { useRouter } from 'vue-router';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Button from 'dashboard/components-next/button/Button.vue';

// The "nothing here yet" block every home card uses: what's missing, why it
// matters, and a button straight to the screen that sets it up.
const props = defineProps({
  icon: { type: String, required: true },
  title: { type: String, required: true },
  description: { type: String, default: '' },
  actionLabel: { type: String, default: '' },
  actionTo: { type: Object, default: null },
});

const router = useRouter();
const goToAction = () => router.push(props.actionTo);
</script>

<template>
  <div
    class="flex flex-col items-center justify-center flex-1 gap-1.5 px-4 py-6 text-center"
  >
    <Icon :icon="icon" class="size-5 text-n-slate-10" />
    <p class="mb-0 text-sm font-medium text-n-slate-12">{{ title }}</p>
    <p v-if="description" class="max-w-xs mb-0 text-xs text-n-slate-11">
      {{ description }}
    </p>
    <Button
      v-if="actionLabel && actionTo"
      :label="actionLabel"
      icon="i-lucide-arrow-right"
      sm
      faded
      trailing-icon
      class="mt-1.5"
      @click="goToAction"
    />
  </div>
</template>
