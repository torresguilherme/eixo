<script setup>
import { ref } from 'vue';
import { useI18n } from 'vue-i18n';
import Dialog from 'dashboard/components-next/dialog/Dialog.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import SafetyGuide from './SafetyGuide.vue';

const { t } = useI18n();
const dialogRef = ref(null);

defineExpose({ open: () => dialogRef.value?.open() });
</script>

<template>
  <Dialog
    ref="dialogRef"
    width="2xl"
    overflow-y-auto
    :title="t('WHATSAPP_GUIDE.TITLE')"
  >
    <SafetyGuide />
    <template #footer>
      <Button
        slate
        faded
        type="button"
        class="self-end"
        :label="t('WHATSAPP_GUIDE.CLOSE')"
        @click="dialogRef.close()"
      />
    </template>
  </Dialog>
</template>
