<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useCrmDealLossReasonsStore } from 'dashboard/stores/crm/dealLossReasons';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import AutocompleteInput from 'dashboard/components-next/autocomplete/AutocompleteInput.vue';
import { suggestionList } from 'dashboard/helper/suggestions';

const { t } = useI18n();
const store = useCrmDealLossReasonsStore();

const newName = ref('');
// Draft names keyed by reason id, so a rename is only sent once it changes.
const drafts = ref({});
// Enter followed by blur must not send the same rename twice.
const renaming = new Set();

const reasons = computed(() => store.getLossReasons);
const reasonSuggestions = computed(() =>
  suggestionList(
    t,
    'CRM.SUGGESTIONS.LOSS_REASONS',
    reasons.value.map(reason => reason.name)
  )
);
const isSaving = computed(() => store.getUIFlags.savingItem);

const draftOf = reason => drafts.value[reason.id] ?? reason.name;

const setDraft = (reason, value) => {
  drafts.value = { ...drafts.value, [reason.id]: value };
};

const clearDraft = id => {
  const { [id]: _removed, ...rest } = drafts.value;
  drafts.value = rest;
};

const addReason = async () => {
  const name = newName.value.trim();
  if (!name) return;
  try {
    const position = reasons.value.length
      ? Math.max(...reasons.value.map(reason => reason.position)) + 1
      : 0;
    await store.save({ name, position });
    newName.value = '';
    useAlert(t('CRM.SETTINGS.LOSS_REASONS.CREATED'));
  } catch (error) {
    useAlert(error.message || t('CRM.SETTINGS.SAVE_ERROR'));
  }
};

const renameReason = async reason => {
  const name = draftOf(reason).trim();
  if (renaming.has(reason.id)) return;
  if (!name || name === reason.name) {
    clearDraft(reason.id);
    return;
  }
  renaming.add(reason.id);
  try {
    await store.save({ id: reason.id, name, position: reason.position });
    clearDraft(reason.id);
    useAlert(t('CRM.SETTINGS.LOSS_REASONS.UPDATED'));
  } catch (error) {
    useAlert(error.message || t('CRM.SETTINGS.SAVE_ERROR'));
  } finally {
    renaming.delete(reason.id);
  }
};

const deleteReason = async reason => {
  try {
    await store.delete(reason.id);
    useAlert(t('CRM.SETTINGS.LOSS_REASONS.DELETED'));
  } catch (error) {
    useAlert(error.message || t('CRM.SETTINGS.DELETE_ERROR'));
  }
};

onMounted(async () => {
  try {
    await store.ensureLoaded();
  } catch (error) {
    useAlert(error.message || t('CRM.COMMON.GENERIC_ERROR'));
  }
});
</script>

<template>
  <section class="flex flex-col gap-3">
    <div class="flex flex-col gap-1">
      <h2 class="mb-0 text-base font-medium text-n-slate-12">
        {{ t('CRM.SETTINGS.LOSS_REASONS.TITLE') }}
      </h2>
      <p class="mb-0 text-sm text-n-slate-11">
        {{ t('CRM.SETTINGS.LOSS_REASONS.SUBTITLE') }}
      </p>
    </div>

    <ul class="flex flex-col gap-2 m-0 list-none">
      <li
        v-for="reason in reasons"
        :key="reason.id"
        class="flex items-center gap-2"
      >
        <Input
          :model-value="draftOf(reason)"
          :aria-label="t('CRM.SETTINGS.LOSS_REASONS.NAME')"
          class="flex-1"
          @update:model-value="value => setDraft(reason, value)"
          @enter="renameReason(reason)"
          @blur="renameReason(reason)"
        />
        <ConfirmButton
          variant="ghost"
          color="slate"
          confirm-color="ruby"
          size="xs"
          icon="i-lucide-trash-2"
          :aria-label="t('CRM.COMMON.DELETE')"
          @click="deleteReason(reason)"
        />
      </li>
    </ul>

    <form class="flex items-center gap-2" @submit.prevent="addReason">
      <AutocompleteInput
        v-model="newName"
        :suggestions="reasonSuggestions"
        :placeholder="t('CRM.SETTINGS.LOSS_REASONS.NEW_PLACEHOLDER')"
        class="flex-1"
      />
      <Button
        type="submit"
        size="sm"
        icon="i-lucide-plus"
        :label="t('CRM.SETTINGS.LOSS_REASONS.ADD')"
        :is-loading="isSaving"
        :disabled="!newName.trim()"
      />
    </form>
  </section>
</template>
