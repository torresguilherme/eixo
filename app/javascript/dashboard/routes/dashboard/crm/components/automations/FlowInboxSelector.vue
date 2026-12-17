<script setup>
import { computed } from 'vue';
import { useMapGetter } from 'dashboard/composables/store';

// The inboxes (channels) a flow is allowed to run on. No selection means the flow applies
// to the whole account, so the binding stays opt-in.
const inboxIds = defineModel({ type: Array, required: true });

const allInboxes = useMapGetter('inboxes/getAllInboxes');
const inboxes = computed(() => allInboxes.value || []);

const toggleInbox = id => {
  inboxIds.value = inboxIds.value.includes(id)
    ? inboxIds.value.filter(value => value !== id)
    : [...inboxIds.value, id];
};
</script>

<template>
  <div class="flex flex-col gap-2">
    <div class="flex flex-col">
      <span class="text-sm font-medium text-n-slate-12">
        {{ $t('CRM.AUTOMATIONS.INBOXES.TITLE') }}
      </span>
      <span class="text-xs text-n-slate-11">
        {{ $t('CRM.AUTOMATIONS.INBOXES.HINT') }}
      </span>
    </div>

    <div v-if="inboxes.length" class="flex flex-wrap gap-1">
      <button
        v-for="inbox in inboxes"
        :key="inbox.id"
        type="button"
        class="px-2 text-xs rounded-md border-0 outline outline-1 outline-n-weak h-7"
        :class="
          inboxIds.includes(inbox.id)
            ? 'bg-n-brand-solid text-white'
            : 'bg-n-alpha-black2 text-n-slate-11'
        "
        @click="toggleInbox(inbox.id)"
      >
        {{ inbox.name }}
      </button>
    </div>

    <span v-if="!inboxIds.length" class="text-xs text-n-slate-10">
      {{ $t('CRM.AUTOMATIONS.INBOXES.ALL_INBOXES') }}
    </span>
  </div>
</template>
