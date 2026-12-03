<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import NextButton from 'dashboard/components-next/button/Button.vue';

const props = defineProps({
  step: { type: Object, required: true },
  status: { type: String, default: 'pending' },
  isDetected: { type: Boolean, default: false },
});

defineEmits(['open', 'toggle', 'markDone']);

const { t } = useI18n();

const isDone = computed(() => props.status === 'done');
const isSkipped = computed(() => props.status === 'skipped');
</script>

<template>
  <div
    class="flex items-start gap-3 px-3 py-3 border-t border-n-weak first:border-t-0"
  >
    <div
      class="flex items-center justify-center mt-0.5 size-8 rounded-lg flex-shrink-0"
      :class="
        isDone ? 'bg-n-teal-3 text-n-teal-11' : 'bg-n-alpha-2 text-n-slate-11'
      "
    >
      <Icon v-if="isDone" icon="i-lucide-check" class="size-4" />
      <Icon v-else :icon="step.icon" class="size-4" />
    </div>

    <div class="flex-1 min-w-0">
      <div class="flex flex-wrap items-center gap-x-2">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t(step.titleKey) }}
        </span>
        <span v-if="isDone" class="text-xs text-n-teal-11">
          {{
            isDetected
              ? t('SETUP_GUIDE.BADGES.AUTO')
              : t('SETUP_GUIDE.BADGES.DONE')
          }}
        </span>
        <span v-else-if="isSkipped" class="text-xs text-n-slate-10">
          {{ t('SETUP_GUIDE.BADGES.SKIPPED') }}
        </span>
      </div>
      <p class="mt-0.5 text-sm text-n-slate-11">
        {{ t(step.descriptionKey) }}
      </p>
    </div>

    <div class="flex items-center gap-1.5 flex-shrink-0">
      <NextButton type="button" blue outline xs @click="$emit('open')">
        {{
          isDone
            ? t('SETUP_GUIDE.ACTIONS.OPEN')
            : t('SETUP_GUIDE.ACTIONS.CONFIGURE')
        }}
      </NextButton>

      <template v-if="!isDone">
        <NextButton type="button" slate ghost xs @click="$emit('markDone')">
          {{ t('SETUP_GUIDE.ACTIONS.DONE') }}
        </NextButton>
        <NextButton type="button" slate ghost xs @click="$emit('toggle')">
          {{
            isSkipped
              ? t('SETUP_GUIDE.ACTIONS.RESUME')
              : t('SETUP_GUIDE.ACTIONS.SKIP')
          }}
        </NextButton>
      </template>

      <NextButton
        v-else-if="!isDetected"
        type="button"
        slate
        ghost
        xs
        @click="$emit('markDone')"
      >
        {{ t('SETUP_GUIDE.ACTIONS.REOPEN') }}
      </NextButton>
    </div>
  </div>
</template>
