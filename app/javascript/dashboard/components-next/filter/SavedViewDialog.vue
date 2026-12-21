<script setup>
import { reactive, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Input from 'dashboard/components-next/input/Input.vue';

defineProps({ pending: Boolean });
const emit = defineEmits(['save']);
const { t } = useI18n();
const dialog = ref(null);
const draft = reactive({
  title: '',
  name: '',
  shared: false,
  canReplaceQuery: false,
  replaceQuery: false,
  legacy: false,
});

const open = ({
  title,
  name = '',
  shared = false,
  canReplaceQuery = false,
  legacy = false,
}) => {
  Object.assign(draft, {
    title,
    name,
    shared,
    canReplaceQuery,
    replaceQuery: false,
    legacy,
  });
  dialog.value.open();
};

const close = () => dialog.value.close();
const submit = () => {
  const name = draft.name.trim();
  if (name) {
    emit('save', {
      name,
      shared: draft.shared,
      replaceQuery: draft.replaceQuery,
    });
  }
};

defineExpose({ open, close });
</script>

<template>
  <Dialog
    ref="dialog"
    width="sm"
    :title="draft.title"
    :description="draft.legacy ? t('CRM.VIEWS.IMPORT_DESCRIPTION') : ''"
    :confirm-button-label="t('CRM.VIEWS.SAVE')"
    :is-loading="pending"
    :disable-close="pending"
    :disable-confirm-button="pending || !draft.name.trim()"
    @confirm="submit"
  >
    <form class="flex flex-col gap-3" @submit.prevent="submit">
      <Input
        v-model="draft.name"
        :label="t('CRM.VIEWS.NAME_PLACEHOLDER')"
        maxlength="255"
        :disabled="pending"
      />
      <label class="flex items-start gap-2 text-sm text-n-slate-12">
        <input
          v-model="draft.shared"
          type="checkbox"
          class="mt-0.5"
          :disabled="pending"
        />
        <span>{{ t('CRM.VIEWS.SHARE') }}</span>
      </label>
      <label
        v-if="draft.canReplaceQuery"
        class="flex items-start gap-2 text-sm text-n-slate-12"
      >
        <input
          v-model="draft.replaceQuery"
          type="checkbox"
          class="mt-0.5"
          :disabled="pending"
        />
        <span>{{ t('CRM.VIEWS.USE_CURRENT_FILTERS') }}</span>
      </label>
      <button type="submit" class="hidden" />
    </form>
  </Dialog>
</template>
