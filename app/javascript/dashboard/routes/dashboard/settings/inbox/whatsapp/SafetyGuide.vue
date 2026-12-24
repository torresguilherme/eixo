<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';

const { t } = useI18n();

const PRACTICES = [
  'INFRASTRUCTURE',
  'LEGITIMATE_NUMBER',
  'IDENTIFY',
  'INBOUND_FIRST',
  'NO_BULK',
  'VOLUME',
  'RELEVANCE',
  'RESPECT',
  'DEPARTMENTS',
  'MONITOR',
];

const practices = computed(() =>
  PRACTICES.map(key => ({
    key,
    title: t(`WHATSAPP_GUIDE.PRACTICES.${key}.TITLE`),
    text: t(`WHATSAPP_GUIDE.PRACTICES.${key}.TEXT`),
  }))
);
</script>

<template>
  <div class="flex flex-col gap-6 text-sm leading-6 text-n-slate-11">
    <p class="m-0 text-pretty">{{ t('WHATSAPP_GUIDE.INTRO') }}</p>
    <ol class="flex flex-col gap-4 p-0 m-0 list-none">
      <li
        v-for="(practice, index) in practices"
        :key="practice.key"
        class="grid grid-cols-[1.5rem_1fr] gap-x-2"
      >
        <span class="tabular-nums text-n-slate-11" aria-hidden="true">
          {{ index + 1 }}
        </span>
        <div>
          <h4 class="m-0 text-sm font-medium leading-6 text-n-slate-12">
            {{ practice.title }}
          </h4>
          <p class="m-0 text-pretty">{{ practice.text }}</p>
        </div>
      </li>
    </ol>
    <div class="pt-5 border-t border-n-weak">
      <h4 class="m-0 text-sm font-medium leading-6 text-n-slate-12">
        {{ t('WHATSAPP_GUIDE.NOTICE.TITLE') }}
      </h4>
      <p class="m-0 text-pretty">{{ t('WHATSAPP_GUIDE.NOTICE.TEXT') }}</p>
    </div>
  </div>
</template>
