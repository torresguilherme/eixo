<script setup>
import { computed, reactive, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import SidePanel from 'dashboard/components-next/side-panel/SidePanel.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import ConfirmButton from 'dashboard/components-next/button/ConfirmButton.vue';
import { useAlert } from 'dashboard/composables';
import { usePixChargesStore } from 'dashboard/stores/pix/charges';

const { t } = useI18n();
const chargesStore = usePixChargesStore();

const panelRef = ref(null);
const isSaving = ref(false);
const isRotating = ref(false);
const form = reactive({ pixKey: '', receiverName: '', receiverCity: '' });

const secret = computed(() => chargesStore.getWebhookSecret);
const bacenUrl = computed(() => chargesStore.getBacenWebhookUrl);

const syncFromStore = () => {
  const receiver = chargesStore.getReceiver;
  form.pixKey = receiver.pixKey || '';
  form.receiverName = receiver.receiverName || '';
  form.receiverCity = receiver.receiverCity || '';
};

// Loading the receiver and the signing secret here keeps the page that opens
// the panel free of Pix-specific request plumbing.
const open = async () => {
  panelRef.value?.open();
  syncFromStore();
  try {
    await chargesStore.fetchReceiver();
    await chargesStore.fetchWebhookSecret();
  } catch {
    // The store surfaces the error message.
  }
  syncFromStore();
};

const close = () => panelRef.value?.close();

const handleSave = async () => {
  isSaving.value = true;
  try {
    await chargesStore.updateReceiver({
      pix_receiver: {
        pix_key: form.pixKey,
        receiver_name: form.receiverName,
        receiver_city: form.receiverCity,
      },
    });
    useAlert(t('PIX.SETTINGS.SAVE_SUCCESS'));
    syncFromStore();
  } catch (error) {
    useAlert(error.message || t('PIX.SETTINGS.SAVE_ERROR'));
  } finally {
    isSaving.value = false;
  }
};

const handleRotate = async () => {
  isRotating.value = true;
  try {
    await chargesStore.rotateWebhookSecret();
    useAlert(t('PIX.SETTINGS.ROTATE_SUCCESS'));
  } catch (error) {
    useAlert(error.message || t('PIX.SETTINGS.ROTATE_ERROR'));
  } finally {
    isRotating.value = false;
  }
};

const copyText = async text => {
  try {
    await navigator.clipboard.writeText(text);
    useAlert(t('PIX.COMMON.COPIED'));
  } catch {
    useAlert(t('PIX.COMMON.GENERIC_ERROR'));
  }
};

const copySecret = () => copyText(secret.value);

defineExpose({ open, close });
</script>

<template>
  <SidePanel
    ref="panelRef"
    width="xl"
    :title="t('PIX.SETTINGS.TITLE')"
    :description="t('PIX.SETTINGS.DESCRIPTION')"
  >
    <div class="flex flex-col gap-6">
      <div class="flex flex-col gap-4">
        <Input v-model="form.pixKey" :label="t('PIX.FORM.PIX_KEY')" />
        <div class="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Input
            v-model="form.receiverName"
            :label="t('PIX.FORM.RECEIVER_NAME')"
          />
          <Input
            v-model="form.receiverCity"
            :label="t('PIX.FORM.RECEIVER_CITY')"
          />
        </div>
      </div>

      <div class="flex flex-col gap-2 p-4 border rounded-xl border-n-weak">
        <span class="text-sm font-medium text-n-slate-12">
          {{ t('PIX.SETTINGS.WEBHOOK_TITLE') }}
        </span>
        <span class="text-sm text-n-slate-11">
          {{ t('PIX.SETTINGS.WEBHOOK_DESCRIPTION') }}
        </span>
        <div v-if="secret" class="flex items-center gap-2">
          <input
            readonly
            :value="secret"
            class="flex-1 p-2 font-mono text-xs reset-base border rounded-lg border-n-weak bg-n-alpha-black2 text-n-slate-12"
          />
          <Button
            variant="outline"
            color="slate"
            size="sm"
            icon="i-lucide-copy"
            :aria-label="t('PIX.COMMON.COPY')"
            @click="copySecret"
          />
          <ConfirmButton
            variant="outline"
            color="slate"
            confirm-color="ruby"
            size="sm"
            icon="i-lucide-refresh-cw"
            :is-loading="isRotating"
            :label="t('PIX.SETTINGS.ROTATE')"
            @click="handleRotate"
          />
        </div>
        <span v-else class="text-sm text-n-slate-11">
          {{ t('PIX.SETTINGS.WEBHOOK_LOADING') }}
        </span>
        <template v-if="bacenUrl">
          <span class="mt-2 text-sm font-medium text-n-slate-12">
            {{ t('PIX.SETTINGS.BACEN_TITLE') }}
          </span>
          <span class="text-sm text-n-slate-11">
            {{ t('PIX.SETTINGS.BACEN_DESCRIPTION') }}
          </span>
          <div class="flex items-center gap-2">
            <input
              readonly
              :value="bacenUrl"
              class="flex-1 p-2 font-mono text-xs reset-base border rounded-lg border-n-weak bg-n-alpha-black2 text-n-slate-12"
            />
            <Button
              variant="outline"
              color="slate"
              size="sm"
              icon="i-lucide-copy"
              :aria-label="t('PIX.COMMON.COPY')"
              @click="copyText(bacenUrl)"
            />
          </div>
        </template>
      </div>
    </div>

    <template #footer>
      <div class="flex items-center justify-end gap-2">
        <Button
          variant="outline"
          color="slate"
          :label="t('PIX.COMMON.CANCEL')"
          @click="close"
        />
        <Button
          color="blue"
          :label="t('PIX.COMMON.SAVE')"
          :is-loading="isSaving"
          @click="handleSave"
        />
      </div>
    </template>
  </SidePanel>
</template>
