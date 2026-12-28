<script setup>
import { computed, inject, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useRoute, useRouter } from 'vue-router';
import DataExportsAPI from 'dashboard/api/dataExports';
import Button from 'dashboard/components-next/button/Button.vue';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import { interfaceLocale } from 'dashboard/helper/interfaceLocale';
import { HOSTED_DEMO_LINKS } from 'shared/constants/hostedDemo';
import DataOperationList from '../settings/data/components/DataOperationList.vue';
import { exportErrorMessage } from '../settings/data/exportError';
import { useConversationExportAccess } from '../settings/reports/conversationExports/useConversationExportAccess';
import { HOSTED_DEMO_CONTEXT, HOSTED_DEMO_STATUS } from './useHostedDemo';

const { t } = useI18n();
const route = useRoute();
const router = useRouter();
const { demo, loaded, failed, canExport, refresh } =
  inject(HOSTED_DEMO_CONTEXT);
const canExportConversations = useConversationExportAccess();
const rows = ref([]);
const hasMore = ref(false);
const exportAccess = ref(null);
const historyError = ref('');
const creationError = ref('');
const creating = ref('');
const { run, abort, isPending } = useAbortableRequest();

const dates = computed(() => {
  const formatDate = new Intl.DateTimeFormat(interfaceLocale(), {
    dateStyle: 'medium',
    timeStyle: 'short',
  });
  return [
    [t('HOSTED_DEMO.DATA.TRIAL_END'), demo.value?.expires_at],
    [t('HOSTED_DEMO.DATA.EXPORT_END'), demo.value?.retention_ends_at],
  ]
    .filter(([, timestamp]) => timestamp)
    .map(([label, timestamp]) => ({
      label,
      timestamp,
      formatted: formatDate.format(new Date(timestamp)),
    }));
});

const loadHistory = async ({ older = false } = {}) => {
  historyError.value = '';
  try {
    await run(async signal => {
      const beforeId = older ? rows.value.at(-1)?.id : undefined;
      const { data } = await DataExportsAPI.get({ beforeId, signal });
      if (signal.aborted) return;
      exportAccess.value = true;
      rows.value = older ? [...rows.value, ...data.payload] : data.payload;
      hasMore.value = data.has_more;
    });
  } catch (error) {
    if (error.response?.status === 403) {
      exportAccess.value = false;
    } else {
      historyError.value = t('HOSTED_DEMO.DATA.HISTORY_ERROR');
    }
  }
};

watch(
  [() => route.params.accountId, canExport],
  () => {
    abort();
    rows.value = [];
    hasMore.value = false;
    exportAccess.value = null;
    creating.value = '';
    creationError.value = '';
    if (canExport.value) loadHistory();
  },
  { immediate: true }
);

const openExport = dataExportId =>
  router.push({ name: 'settings_data_export_show', params: { dataExportId } });

const contactFormats = computed(() => [
  { format: 'csv', label: t('HOSTED_DEMO.DATA.CONTACTS_CSV') },
  { format: 'xlsx', label: t('HOSTED_DEMO.DATA.CONTACTS_XLSX') },
  { format: 'pdf', label: t('HOSTED_DEMO.DATA.CONTACTS_PDF') },
]);

const createExport = async (dataType, format) => {
  if (creating.value || !canExport.value) return;
  const { accountId } = route.params;
  creating.value = format || dataType;
  creationError.value = '';
  try {
    const selection = { data_type: dataType };
    if (dataType === 'conversations') selection.include_message_history = true;
    if (format) selection.file_format = format;
    const { data } = await DataExportsAPI.create(selection);
    if (route.params.accountId === accountId && canExport.value) {
      await openExport(data.id);
    }
  } catch (error) {
    if (route.params.accountId === accountId) {
      creationError.value = exportErrorMessage(error, t);
    }
  } finally {
    if (route.params.accountId === accountId) creating.value = '';
  }
};
</script>

<template>
  <div class="min-h-0 w-full overflow-y-auto px-4 pb-8 pt-6 sm:px-8">
    <div class="mx-auto flex max-w-4xl flex-col gap-6">
      <header class="flex flex-col gap-2">
        <h1 class="text-heading-1 text-n-slate-12">
          {{ $t('HOSTED_DEMO.DATA.TITLE') }}
        </h1>
        <p class="mb-0 text-body-main text-n-slate-11">
          {{ $t('HOSTED_DEMO.DATA.DESCRIPTION') }}
        </p>
      </header>
      <p v-if="!loaded" role="status" class="text-n-slate-11">
        {{ $t('HOSTED_DEMO.DATA.LOADING') }}
      </p>
      <div
        v-else-if="failed && !demo"
        class="flex flex-wrap items-center gap-3"
      >
        <span role="alert">{{ $t('HOSTED_DEMO.DATA.LOAD_ERROR') }}</span>
        <Button faded :label="$t('DATA_EXPORTS.RETRY')" @click="refresh" />
      </div>
      <p v-else-if="!demo" class="text-n-slate-11">
        {{ $t('HOSTED_DEMO.DATA.UNAVAILABLE') }}
      </p>
      <template v-else>
        <dl
          v-if="dates.length"
          class="m-0 grid gap-4 rounded-xl border border-n-weak bg-n-alpha-1 p-4 sm:grid-cols-2"
        >
          <div v-for="{ label, timestamp, formatted } in dates" :key="label">
            <dt class="text-sm text-n-slate-11">{{ label }}</dt>
            <dd class="m-0 font-semibold tabular-nums">
              <time :datetime="timestamp">{{ formatted }}</time>
            </dd>
          </div>
        </dl>
        <p
          v-if="demo.status === HOSTED_DEMO_STATUS.EXPORT_ONLY"
          class="mb-0 text-sm"
        >
          {{ $t('HOSTED_DEMO.DATA.EXPORT_ONLY') }}
        </p>
        <p
          v-else-if="demo.status === HOSTED_DEMO_STATUS.EXPIRED"
          class="mb-0 text-sm"
        >
          {{ $t('HOSTED_DEMO.DATA.EXPIRED') }}
        </p>
        <section v-if="canExport" class="flex flex-col gap-3">
          <h2 class="text-heading-2">{{ $t('HOSTED_DEMO.DATA.EXPORT') }}</h2>
          <p v-if="exportAccess === false" class="mb-0 text-sm text-n-slate-11">
            {{ $t('HOSTED_DEMO.DATA.NO_PERMISSION') }}
          </p>
          <template v-else>
            <p class="mb-0 text-sm text-n-slate-11">
              {{ $t('HOSTED_DEMO.DATA.EXPORT_DESCRIPTION') }}
            </p>
            <div v-if="exportAccess" class="flex flex-wrap gap-2">
              <Button
                v-for="{ format, label } in contactFormats"
                :key="format"
                faded
                :label="label"
                :disabled="Boolean(creating)"
                :is-loading="creating === format"
                @click="createExport('contacts', format)"
              />
              <Button
                v-if="canExportConversations"
                faded
                :label="$t('HOSTED_DEMO.DATA.CONVERSATIONS_ZIP')"
                :disabled="Boolean(creating)"
                :is-loading="creating === 'conversations'"
                @click="createExport('conversations')"
              />
            </div>
            <p
              v-if="creationError"
              role="alert"
              class="mb-0 text-sm text-n-ruby-11"
            >
              {{ creationError }}
            </p>
            <DataOperationList
              v-if="rows.length"
              :items="rows"
              type="export"
              @open="openExport"
            />
            <p
              v-if="isPending"
              role="status"
              class="mb-0 text-sm text-n-slate-11"
            >
              {{ $t('HOSTED_DEMO.DATA.LOADING_EXPORTS') }}
            </p>
            <p
              v-else-if="exportAccess && !rows.length"
              class="mb-0 text-sm text-n-slate-11"
            >
              {{ $t('HOSTED_DEMO.DATA.EMPTY_EXPORTS') }}
            </p>
            <div v-if="historyError" class="flex flex-wrap items-center gap-3">
              <span role="alert">{{ historyError }}</span>
              <Button
                faded
                :label="$t('DATA_EXPORTS.RETRY')"
                @click="loadHistory()"
              />
            </div>
            <Button
              v-else-if="hasMore"
              faded
              class="self-start"
              :is-loading="isPending"
              :label="$t('HOSTED_DEMO.DATA.LOAD_OLDER')"
              @click="loadHistory({ older: true })"
            />
          </template>
        </section>
        <div class="grid gap-4 border-t border-n-weak pt-5 sm:grid-cols-2">
          <section class="flex flex-col gap-2">
            <h2 class="text-heading-2">
              {{ $t('HOSTED_DEMO.LINKS.INSTALL') }}
            </h2>
            <p class="mb-0 text-sm text-n-slate-11">
              {{ $t('HOSTED_DEMO.DATA.INSTALL_DESCRIPTION') }}
            </p>
            <a
              class="self-start py-1 text-sm font-semibold text-link"
              :href="HOSTED_DEMO_LINKS.install"
            >
              {{ $t('HOSTED_DEMO.DATA.INSTALL_ACTION') }}
            </a>
          </section>
          <section class="flex flex-col gap-2">
            <h2 class="text-heading-2">
              {{ $t('HOSTED_DEMO.DATA.SERVICES') }}
            </h2>
            <p class="mb-0 text-sm text-n-slate-11">
              {{ $t('HOSTED_DEMO.DATA.SERVICES_DESCRIPTION') }}
            </p>
            <a
              class="self-start py-1 text-sm font-semibold text-link"
              :href="HOSTED_DEMO_LINKS.services"
            >
              {{ $t('HOSTED_DEMO.DATA.SERVICES_ACTION') }}
            </a>
          </section>
        </div>
      </template>
    </div>
  </div>
</template>
