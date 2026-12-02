<script setup>
import { computed, onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAdmin } from 'dashboard/composables/useAdmin';
import { useTrackingLinksStore } from 'dashboard/stores/tracking/links';
import { useTrackingCampaignsStore } from 'dashboard/stores/tracking/campaigns';
import {
  activeLabelKey,
  formatTrackingCurrency,
} from 'dashboard/helper/tracking/constants';

import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import WootLabel from 'dashboard/components-next/label/Label.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import EmptyStateLayout from 'dashboard/components-next/EmptyStateLayout.vue';

import TrackingPageLayout from '../components/TrackingPageLayout.vue';
import ChannelBadge from '../components/ChannelBadge.vue';
import LinkFormDialog from '../components/LinkFormDialog.vue';

const { t } = useI18n();
const { isAdmin } = useAdmin();

const linksStore = useTrackingLinksStore();
const campaignsStore = useTrackingCampaignsStore();

const formRef = ref(null);

const links = computed(() => linksStore.getLinks);
const campaigns = computed(() => campaignsStore.getCampaigns);
const uiFlags = computed(() => linksStore.getUIFlags);
const isLoading = computed(
  () => uiFlags.value.fetchingList && !links.value.length
);
const isDeleting = computed(() => uiFlags.value.deletingItem);
const isSubmitting = computed(
  () => uiFlags.value.creatingItem || uiFlags.value.updatingItem
);

const utmLabel = link =>
  [link.source, link.medium, link.campaign].filter(Boolean).join(' / ') || '—';

const publicUrl = redirectPath => `${window.location.origin}${redirectPath}`;

const fetchLinks = async () => {
  try {
    await linksStore.get();
  } catch (error) {
    useAlert(error.message || t('TRACKING.COMMON.GENERIC_ERROR'));
  }
};

const handleCreate = () => formRef.value?.open();
const handleEdit = link => formRef.value?.open({ link });

// The API expects a snake_case body nested under `tracking_link`.
const buildLinkPayload = form => ({
  tracking_link: {
    name: form.name,
    source: form.source || null,
    medium: form.medium || null,
    campaign: form.campaign || null,
    content: form.content || null,
    term: form.term || null,
    message: form.message || null,
    whatsapp_number: form.whatsappNumber || null,
    investment:
      form.investment === '' || form.investment === null
        ? null
        : Number(form.investment),
    active: Boolean(form.active),
    tracking_campaign_id: form.trackingCampaignId || null,
  },
});

const handleSubmit = async form => {
  try {
    const payload = buildLinkPayload(form);
    if (form.id) await linksStore.update(form.id, payload);
    else await linksStore.create(payload);
    formRef.value?.close();
  } catch (error) {
    useAlert(error.message || t('TRACKING.COMMON.GENERIC_ERROR'));
  }
};

const handleDelete = async link => {
  try {
    await linksStore.delete(link.id);
  } catch (error) {
    useAlert(error.message || t('TRACKING.COMMON.GENERIC_ERROR'));
  }
};

const copyUrl = async redirectPath => {
  try {
    await navigator.clipboard.writeText(
      `${window.location.origin}${redirectPath}`
    );
    useAlert(t('TRACKING.COMMON.COPIED'));
  } catch {
    useAlert(t('TRACKING.COMMON.GENERIC_ERROR'));
  }
};

onMounted(async () => {
  try {
    await campaignsStore.get();
  } catch (error) {
    useAlert(error.message || t('TRACKING.COMMON.GENERIC_ERROR'));
  }
  await fetchLinks();
});
</script>

<template>
  <TrackingPageLayout
    :overline="t('TRACKING.NAV.TITLE')"
    :title="t('TRACKING.LINKS.TITLE')"
    :subtitle="t('TRACKING.LINKS.SUBTITLE')"
  >
    <template #actions>
      <Button
        v-if="isAdmin"
        color="blue"
        icon="i-lucide-plus"
        :label="t('TRACKING.LINKS.NEW')"
        @click="handleCreate"
      />
    </template>

    <div v-if="isLoading" class="flex items-center justify-center h-full">
      <Spinner />
    </div>

    <EmptyStateLayout
      v-else-if="!links.length"
      :title="t('TRACKING.LINKS.EMPTY')"
      :subtitle="t('TRACKING.LINKS.EMPTY_SUBTITLE')"
      :show-backdrop="false"
    >
      <template #actions>
        <Button
          v-if="isAdmin"
          color="blue"
          :label="t('TRACKING.LINKS.NEW')"
          @click="handleCreate"
        />
      </template>
    </EmptyStateLayout>

    <table v-else class="w-full text-sm border-separate border-spacing-0">
      <thead class="sticky top-0 z-[1] bg-n-surface-1">
        <tr class="text-start text-n-slate-11">
          <th class="px-6 py-3 font-medium text-start">
            {{ t('TRACKING.LINKS.COLUMNS.NAME') }}
          </th>
          <th class="px-4 py-3 font-medium text-start">
            {{ t('TRACKING.LINKS.COLUMNS.CHANNEL') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
            {{ t('TRACKING.LINKS.COLUMNS.UTM') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start xl:table-cell">
            {{ t('TRACKING.LINKS.COLUMNS.URL') }}
          </th>
          <th class="px-4 py-3 font-medium text-end">
            {{ t('TRACKING.LINKS.COLUMNS.CLICKS') }}
          </th>
          <th class="px-4 py-3 font-medium text-end">
            {{ t('TRACKING.LINKS.COLUMNS.INVESTMENT') }}
          </th>
          <th class="hidden px-4 py-3 font-medium text-start lg:table-cell">
            {{ t('TRACKING.LINKS.COLUMNS.ACTIVE') }}
          </th>
          <th v-if="isAdmin" class="w-24 px-4 py-3">
            {{ t('TRACKING.LINKS.COLUMNS.ACTIONS') }}
          </th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="link in links" :key="link.id" class="group">
          <td class="px-6 py-3 border-t border-n-weak">
            <span class="font-medium text-n-slate-12 line-clamp-1">
              {{ link.name }}
            </span>
          </td>
          <td class="px-4 py-3 border-t border-n-weak">
            <ChannelBadge :channel="link.channel" />
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
            <span class="text-n-slate-11 line-clamp-1">
              {{ utmLabel(link) }}
            </span>
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak xl:table-cell">
            <div class="flex items-center gap-2">
              <span class="text-n-slate-11 truncate max-w-[14rem]">
                {{ publicUrl(link.redirectPath) }}
              </span>
              <Button
                variant="ghost"
                color="slate"
                size="xs"
                icon="i-lucide-copy"
                :aria-label="t('TRACKING.LINKS.COPY_URL')"
                @click="copyUrl(link.redirectPath)"
              />
            </div>
          </td>
          <td
            class="px-4 py-3 border-t border-n-weak text-end tabular-nums text-n-slate-12"
          >
            {{ link.clicksCount }}
          </td>
          <td
            class="px-4 py-3 border-t border-n-weak text-end whitespace-nowrap tabular-nums text-n-slate-12"
          >
            {{ formatTrackingCurrency(link.investment) }}
          </td>
          <td class="hidden px-4 py-3 border-t border-n-weak lg:table-cell">
            <WootLabel
              compact
              :color="link.active ? 'teal' : 'slate'"
              :label="t(activeLabelKey(link.active))"
            />
          </td>
          <td v-if="isAdmin" class="px-4 py-3 border-t border-n-weak">
            <div class="flex items-center justify-end gap-1">
              <Button
                variant="ghost"
                color="slate"
                size="xs"
                icon="i-lucide-pencil"
                :aria-label="t('TRACKING.COMMON.EDIT')"
                @click="handleEdit(link)"
              />
              <ConfirmButton
                variant="ghost"
                color="slate"
                confirm-color="ruby"
                size="xs"
                icon="i-lucide-trash-2"
                :is-loading="isDeleting"
                :aria-label="t('TRACKING.COMMON.DELETE')"
                @click="handleDelete(link)"
              />
            </div>
          </td>
        </tr>
      </tbody>
    </table>

    <LinkFormDialog
      ref="formRef"
      :campaigns="campaigns"
      :is-submitting="isSubmitting"
      @submit="handleSubmit"
    />
  </TrackingPageLayout>
</template>
