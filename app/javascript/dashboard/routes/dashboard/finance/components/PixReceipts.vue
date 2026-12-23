<script setup>
import { onMounted, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import { useAbortableRequest } from 'dashboard/composables/useAbortableRequest';
import PixReceiptsAPI from 'dashboard/api/finance/pixReceipts';
import Button from 'dashboard/components-next/button/Button.vue';
import {
  formatPixCurrency,
  formatPixDateTime,
} from 'dashboard/helper/pix/constants';

defineProps({
  canReconcile: { type: Boolean, required: true },
});

const emit = defineEmits(['reconciled']);
const { t } = useI18n();
const { run, isPending } = useAbortableRequest();

const receipts = ref([]);
const beforeId = ref(null);
const nextBeforeId = ref(null);
const reconcilingId = ref(null);
const loadFailed = ref(false);

const load = async (cursor = null) => {
  loadFailed.value = false;
  try {
    const result = await run(signal => PixReceiptsAPI.get(cursor, { signal }));
    if (!result) return;
    receipts.value = result.data.payload;
    nextBeforeId.value = result.data.next_before_id;
    beforeId.value = cursor;
  } catch {
    loadFailed.value = true;
  }
};

const reconcile = async receipt => {
  reconcilingId.value = receipt.id;
  try {
    await PixReceiptsAPI.reconcile(receipt.id);
    useAlert(t('FINANCE.PIX_RECEIPTS.RECONCILED'));
    emit('reconciled');
    await load(beforeId.value);
  } catch (error) {
    useAlert(
      error.response?.data?.error ||
        error.response?.data?.message ||
        t('FINANCE.PIX_RECEIPTS.RECONCILE_ERROR')
    );
  } finally {
    reconcilingId.value = null;
  }
};

onMounted(() => load());
</script>

<template>
  <section
    v-if="receipts.length || loadFailed || beforeId"
    class="mx-6 mt-4 p-4 border rounded-lg border-n-weak"
  >
    <div class="flex flex-wrap items-center justify-between gap-2">
      <div class="min-w-0">
        <h2 class="mb-0 text-base font-medium">
          {{ t('FINANCE.PIX_RECEIPTS.TITLE') }}
        </h2>
        <!-- Says why these did not post on their own, next to the fix. -->
        <p class="mt-1 mb-0 text-sm text-n-slate-11">
          {{ t('FINANCE.PIX_RECEIPTS.DESCRIPTION') }}
        </p>
      </div>
      <div class="flex flex-wrap gap-2">
        <Button
          v-if="beforeId"
          variant="ghost"
          size="sm"
          :label="t('FINANCE.PIX_RECEIPTS.FIRST_PAGE')"
          :disabled="isPending || !!reconcilingId"
          @click="load()"
        />
        <Button
          v-if="nextBeforeId"
          variant="ghost"
          size="sm"
          :label="t('FINANCE.PIX_RECEIPTS.NEXT_PAGE')"
          :disabled="isPending || !!reconcilingId"
          @click="load(nextBeforeId)"
        />
      </div>
    </div>
    <div v-if="loadFailed" class="flex flex-wrap items-center gap-2">
      <p class="mb-0 text-sm text-n-ruby-11">
        {{ t('FINANCE.PIX_RECEIPTS.LOAD_ERROR') }}
      </p>
      <Button
        size="sm"
        variant="ghost"
        :label="t('FINANCE.PIX_RECEIPTS.RETRY')"
        @click="load(beforeId)"
      />
    </div>
    <ul v-else class="p-0 m-0 list-none divide-y divide-n-weak">
      <li
        v-for="receipt in receipts"
        :key="receipt.id"
        class="flex flex-wrap items-center gap-3 py-2"
      >
        <div class="flex-1 min-w-0 text-sm break-words">
          <p v-if="receipt.description" class="mb-0">
            {{ receipt.description }}
          </p>
          <p class="mb-0 text-n-slate-11">
            {{ formatPixCurrency(receipt.amount) }} ·
            {{ formatPixDateTime(receipt.paid_at) }}
          </p>
        </div>
        <Button
          v-if="canReconcile"
          size="sm"
          :label="t('FINANCE.PIX_RECEIPTS.RECONCILE')"
          :disabled="isPending || !!reconcilingId"
          :is-loading="reconcilingId === receipt.id"
          @click="reconcile(receipt)"
        />
      </li>
    </ul>
  </section>
</template>
