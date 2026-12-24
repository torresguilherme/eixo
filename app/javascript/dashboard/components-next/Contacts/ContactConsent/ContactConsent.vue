<script setup>
import { computed, reactive, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import OutreachAPI from 'dashboard/api/outreach';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';

const props = defineProps({
  contactId: { type: [Number, String], required: true },
});

const { t, locale } = useI18n();

const preference = ref(null);
const hasError = ref(false);
const isSaving = ref(false);
const showHistory = ref(false);
const draft = reactive({ decision: '', source: 'conversation', note: '' });

const status = computed(() => {
  if (preference.value.do_not_contact) return 'BLOCKED';
  return { granted: 'GRANTED', revoked: 'REVOKED' }[
    preference.value.marketing_status
  ];
});

const statusText = computed(() =>
  status.value
    ? t(`CONTACT_CONSENT.STATUS.${status.value}`)
    : t('CONTACT_CONSENT.STATUS.UNKNOWN')
);

const statusHint = computed(() =>
  status.value
    ? t(`CONTACT_CONSENT.HINT.${status.value}`)
    : t('CONTACT_CONSENT.HINT.UNKNOWN')
);

const decisions = computed(() => {
  const { do_not_contact: isBlocked, marketing_status: marketing } =
    preference.value;
  if (isBlocked) return ['unblocked'];
  return [
    ...(marketing === 'granted' ? [] : ['granted']),
    ...(marketing === 'revoked' ? [] : ['revoked']),
    'blocked',
  ];
});

const sources = computed(() =>
  [
    'conversation',
    'form',
    'in_person',
    'phone',
    'contract',
    'import',
    'other',
  ].map(value => ({
    value,
    label: t(`CONTACT_CONSENT.SOURCE.${value.toUpperCase()}`),
  }))
);

const formatDate = value =>
  new Intl.DateTimeFormat(locale.value.replace('_', '-'), {
    dateStyle: 'short',
    timeStyle: 'short',
  }).format(new Date(value));

const historyLine = event =>
  [
    formatDate(event.created_at),
    t(`CONTACT_CONSENT.SOURCE.${event.source.toUpperCase()}`),
    event.recorded_by,
  ]
    .filter(Boolean)
    .join(', ');

const load = async () => {
  const requested = props.contactId;
  preference.value = null;
  hasError.value = false;
  draft.decision = '';
  try {
    const { data } = await OutreachAPI.getPreference(requested);
    if (requested === props.contactId) preference.value = data;
  } catch (error) {
    if (requested === props.contactId) hasError.value = true;
  }
};

watch(() => props.contactId, load, { immediate: true });

const start = decision =>
  Object.assign(draft, { decision, source: 'conversation', note: '' });

const save = async () => {
  isSaving.value = true;
  try {
    const { data } = await OutreachAPI.updatePreference(props.contactId, {
      decision: draft.decision,
      source: draft.source,
      note: draft.note.trim(),
    });
    preference.value = data;
    draft.decision = '';
    useAlert(t('CONTACT_CONSENT.SAVED'));
  } catch (error) {
    useAlert(t('CONTACT_CONSENT.SAVE_ERROR'));
  } finally {
    isSaving.value = false;
  }
};
</script>

<template>
  <div class="flex flex-col w-full gap-3 text-sm">
    <p v-if="hasError" class="m-0 text-n-slate-11" role="alert">
      {{ t('CONTACT_CONSENT.LOAD_ERROR') }}
    </p>
    <template v-else-if="preference">
      <div>
        <p class="m-0 font-medium leading-6 text-n-slate-12">
          {{ statusText }}
        </p>
        <p class="m-0 leading-5 text-pretty text-n-slate-11">
          {{ statusHint }}
        </p>
      </div>

      <form
        v-if="draft.decision"
        class="flex flex-col gap-3"
        @submit.prevent="save"
      >
        <p class="m-0 text-n-slate-12">
          {{ t(`CONTACT_CONSENT.CONFIRM.${draft.decision.toUpperCase()}`) }}
        </p>
        <Select
          v-model="draft.source"
          :options="sources"
          :aria-label="t('CONTACT_CONSENT.SOURCE_LABEL')"
        />
        <Input
          v-model="draft.note"
          maxlength="500"
          :aria-label="t('CONTACT_CONSENT.NOTE')"
          :placeholder="t('CONTACT_CONSENT.NOTE')"
        />
        <div class="flex gap-2">
          <Button
            sm
            type="submit"
            :label="t('CONTACT_CONSENT.SAVE')"
            :is-loading="isSaving"
            :disabled="isSaving"
          />
          <Button
            sm
            slate
            ghost
            type="button"
            :label="t('CONTACT_CONSENT.CANCEL')"
            :disabled="isSaving"
            @click="draft.decision = ''"
          />
        </div>
      </form>
      <div v-else class="flex flex-wrap gap-2">
        <Button
          v-for="decision in decisions"
          :key="decision"
          sm
          slate
          faded
          type="button"
          :label="t(`CONTACT_CONSENT.ACTION.${decision.toUpperCase()}`)"
          @click="start(decision)"
        />
      </div>

      <div v-if="preference.history.length">
        <Button
          sm
          slate
          link
          type="button"
          :aria-expanded="showHistory"
          :label="
            showHistory
              ? t('CONTACT_CONSENT.HIDE_HISTORY')
              : t('CONTACT_CONSENT.SHOW_HISTORY')
          "
          @click="showHistory = !showHistory"
        />
        <ul
          v-if="showHistory"
          class="flex flex-col gap-3 p-0 mt-3 mb-0 list-none"
        >
          <li v-for="event in preference.history" :key="event.id">
            <p class="m-0 leading-5 text-n-slate-12">
              {{ t(`CONTACT_CONSENT.EVENT.${event.decision.toUpperCase()}`) }}
            </p>
            <p class="m-0 text-xs leading-5 text-n-slate-11">
              {{ historyLine(event) }}
            </p>
            <p
              v-if="event.note"
              class="m-0 text-xs leading-5 break-words text-n-slate-11"
            >
              {{ event.note }}
            </p>
          </li>
        </ul>
      </div>
    </template>
  </div>
</template>
