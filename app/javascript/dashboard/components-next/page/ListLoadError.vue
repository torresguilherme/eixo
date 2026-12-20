<script setup>
import Button from 'dashboard/components-next/button/Button.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

defineProps({
  error: {
    type: String,
    required: true,
    validator: value => ['failed', 'forbidden'].includes(value),
  },
});

const emit = defineEmits(['retry']);
</script>

<template>
  <EmptyStateLayout
    role="alert"
    class="min-h-40 px-4"
    :title="
      error === 'forbidden'
        ? $t('GENERAL.LIST_ERROR.FORBIDDEN')
        : $t('GENERAL.LIST_ERROR.TITLE')
    "
    subtitle=""
    :show-backdrop="false"
    :icon="
      error === 'forbidden' ? 'i-lucide-lock-keyhole' : 'i-lucide-circle-alert'
    "
  >
    <template #actions>
      <Button
        v-if="error !== 'forbidden'"
        type="button"
        variant="outline"
        color="slate"
        size="sm"
        :label="$t('GENERAL.LIST_ERROR.RETRY')"
        @click="emit('retry')"
      />
    </template>
  </EmptyStateLayout>
</template>
