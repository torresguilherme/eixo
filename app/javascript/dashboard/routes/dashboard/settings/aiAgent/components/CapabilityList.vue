<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';

// What the server says this agent can do (AiAgents::Capabilities), never a list of its own.
const props = defineProps({
  agent: { type: Object, required: true },
});

const { t } = useI18n();

const groups = computed(() => {
  const { can = [], off = [], cannot = [] } = props.agent.capabilities || {};
  return [
    { key: 'CAN', icon: 'i-lucide-check text-n-teal-11', items: can },
    { key: 'OFF', icon: 'i-lucide-minus text-n-slate-10', items: off },
    { key: 'CANNOT', icon: 'i-lucide-x text-n-ruby-11', items: cannot },
  ].filter(group => group.items.length);
});
</script>

<template>
  <details v-if="groups.length" class="pb-3 -mt-2 border-b border-n-weak">
    <summary class="text-sm font-medium cursor-pointer text-n-slate-12">
      {{ t('AI_AGENT.CAPABILITIES.TITLE', { name: agent.name }) }}
    </summary>
    <div class="grid gap-5 mt-3 md:grid-cols-2">
      <section
        v-for="group in groups"
        :key="group.key"
        :class="{ 'md:row-span-2': group.key === 'CANNOT' }"
      >
        <h3 class="mb-2 text-sm font-medium text-n-slate-12">
          {{ t(`AI_AGENT.CAPABILITIES.${group.key}`) }}
        </h3>
        <ul class="grid gap-2 p-0 m-0 list-none">
          <li
            v-for="item in group.items"
            :key="item"
            class="flex gap-2 text-sm leading-5 text-n-slate-11"
          >
            <span
              class="mt-0.5 size-4 shrink-0"
              :class="group.icon"
              aria-hidden="true"
            />
            <span class="min-w-0">
              {{ t(`AI_AGENT.CAPABILITIES.ITEMS.${item.toUpperCase()}`) }}
            </span>
          </li>
        </ul>
      </section>
    </div>
    <p class="mt-4 mb-0 text-xs leading-5 text-n-slate-11">
      {{ t('AI_AGENT.CAPABILITIES.HELP') }}
    </p>
  </details>
</template>
