<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';
import Icon from 'dashboard/components-next/icon/Icon.vue';
import Button from 'dashboard/components-next/button/Button.vue';

// The selected step, explained for someone who has never used a CRM: what it
// is, why it matters, how to do it, and one button to go do it.
const props = defineProps({
  step: { type: Object, required: true },
  section: { type: Object, required: true },
  status: { type: String, default: 'pending' },
  isDetected: { type: Boolean, default: false },
  position: { type: Number, required: true },
  total: { type: Number, required: true },
});

defineEmits(['open', 'markDone', 'toggleSkip', 'next']);

const { t, te } = useI18n();

const stepKey = computed(() => props.step.titleKey.replace(/\.TITLE$/, ''));
const isDone = computed(() => props.status === 'done');
const isSkipped = computed(() => props.status === 'skipped');

const howTo = computed(() =>
  [1, 2, 3]
    .map(index => `${stepKey.value}.HOW_${index}`)
    .filter(key => te(key))
    .map(key => t(key))
);
const why = computed(() =>
  te(`${stepKey.value}.WHY`) ? t(`${stepKey.value}.WHY`) : ''
);
const time = computed(() =>
  te(`${stepKey.value}.TIME`) ? t(`${stepKey.value}.TIME`) : ''
);
</script>

<template>
  <article
    class="flex flex-col gap-6 p-6 border rounded-2xl border-n-weak bg-n-solid-1 lg:p-8"
  >
    <header class="flex items-start gap-4">
      <span
        class="flex items-center justify-center size-12 rounded-2xl shrink-0"
        :class="
          isDone ? 'bg-n-teal-3 text-n-teal-11' : 'bg-n-blue-3 text-n-blue-11'
        "
      >
        <Icon :icon="isDone ? 'i-lucide-check' : step.icon" class="size-6" />
      </span>
      <div class="flex-1 min-w-0">
        <p class="text-xs text-n-slate-11">
          {{ t(section.titleKey) }} ·
          {{ t('SETUP_GUIDE.DETAIL.POSITION', { position, total }) }}
        </p>
        <h2 class="text-xl font-semibold text-n-slate-12">
          {{ t(step.titleKey) }}
        </h2>
        <div class="flex flex-wrap items-center gap-2 mt-2">
          <span
            class="px-2 py-0.5 text-xs font-medium rounded-md"
            :class="
              step.essential
                ? 'bg-n-amber-3 text-n-amber-11'
                : 'bg-n-alpha-2 text-n-slate-11'
            "
          >
            {{
              step.essential
                ? t('SETUP_GUIDE.BADGES.ESSENTIAL')
                : t('SETUP_GUIDE.BADGES.OPTIONAL')
            }}
          </span>
          <span
            v-if="time"
            class="inline-flex items-center gap-1 text-xs text-n-slate-11"
          >
            <Icon icon="i-lucide-clock-3" class="size-3.5" />
            {{ time }}
          </span>
          <span
            v-if="isDone"
            class="inline-flex items-center gap-1 text-xs font-medium text-n-teal-11"
          >
            <Icon icon="i-lucide-circle-check" class="size-3.5" />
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
      </div>
    </header>

    <p class="text-sm leading-relaxed text-n-slate-12">
      {{ t(step.descriptionKey) }}
    </p>

    <section v-if="why" class="p-4 rounded-xl bg-n-alpha-1">
      <h3
        class="flex items-center gap-2 mb-1 text-sm font-medium text-n-slate-12"
      >
        <Icon icon="i-lucide-lightbulb" class="size-4 text-n-amber-11" />
        {{ t('SETUP_GUIDE.DETAIL.WHY') }}
      </h3>
      <p class="text-sm leading-relaxed text-n-slate-11">{{ why }}</p>
    </section>

    <section v-if="howTo.length">
      <h3 class="mb-3 text-sm font-medium text-n-slate-12">
        {{ t('SETUP_GUIDE.DETAIL.HOW') }}
      </h3>
      <ol class="list-none flex flex-col gap-3">
        <li
          v-for="(item, index) in howTo"
          :key="item"
          class="flex items-start gap-3"
        >
          <span
            class="flex items-center justify-center text-xs font-semibold rounded-full size-6 shrink-0 bg-n-alpha-2 text-n-slate-12"
          >
            {{ index + 1 }}
          </span>
          <span class="pt-0.5 text-sm text-n-slate-11">{{ item }}</span>
        </li>
      </ol>
    </section>

    <footer
      class="flex flex-wrap items-center gap-2 pt-5 mt-auto border-t border-n-weak"
    >
      <Button
        :label="
          isDone
            ? t('SETUP_GUIDE.ACTIONS.OPEN')
            : t('SETUP_GUIDE.ACTIONS.CONFIGURE_NOW')
        "
        icon="i-lucide-arrow-right"
        trailing-icon
        @click="$emit('open')"
      />
      <Button
        v-if="!isDone || !isDetected"
        :label="
          isDone
            ? t('SETUP_GUIDE.ACTIONS.REOPEN')
            : t('SETUP_GUIDE.ACTIONS.DONE')
        "
        variant="outline"
        color="slate"
        @click="$emit('markDone')"
      />
      <Button
        v-if="!isDone"
        :label="
          isSkipped
            ? t('SETUP_GUIDE.ACTIONS.RESUME')
            : t('SETUP_GUIDE.ACTIONS.SKIP')
        "
        variant="ghost"
        color="slate"
        @click="$emit('toggleSkip')"
      />
      <Button
        v-if="position < total"
        :label="t('SETUP_GUIDE.ACTIONS.NEXT')"
        variant="link"
        color="slate"
        class="ml-auto"
        @click="$emit('next')"
      />
    </footer>
  </article>
</template>
