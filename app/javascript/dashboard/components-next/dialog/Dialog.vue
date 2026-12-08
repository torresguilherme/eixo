<script setup>
import { ref, computed } from 'vue';
import { OnClickOutside } from '@vueuse/components';
import { useI18n } from 'vue-i18n';

import Button from 'dashboard/components-next/button/Button.vue';
import TeleportWithDirection from 'dashboard/components-next/TeleportWithDirection.vue';

const props = defineProps({
  type: {
    type: String,
    default: 'edit',
    validator: value => ['alert', 'edit'].includes(value),
  },
  title: {
    type: String,
    default: '',
  },
  description: {
    type: String,
    default: '',
  },
  cancelButtonLabel: {
    type: String,
    default: '',
  },
  confirmButtonLabel: {
    type: String,
    default: '',
  },
  disableConfirmButton: {
    type: Boolean,
    default: false,
  },
  disableClose: {
    type: Boolean,
    default: false,
  },
  isLoading: {
    type: Boolean,
    default: false,
  },
  showCancelButton: {
    type: Boolean,
    default: true,
  },
  showConfirmButton: {
    type: Boolean,
    default: true,
  },
  // Opt-in cross button in the header, for long dialogs (like the Salesbot editor) where
  // the footer "cancel" is easy to miss. Off by default so every other dialog is unchanged.
  showCloseButton: {
    type: Boolean,
    default: false,
  },
  overflowYAuto: {
    type: Boolean,
    default: false,
  },
  width: {
    type: String,
    default: 'lg',
    validator: value =>
      ['full', '5xl', '4xl', '3xl', '2xl', 'xl', 'lg', 'md', 'sm'].includes(
        value
      ),
  },
  position: {
    type: String,
    default: 'center',
    validator: value => ['center', 'top'].includes(value),
  },
});

const emit = defineEmits(['confirm', 'close']);

const { t } = useI18n();

const dialogRef = ref(null);
const dialogContentRef = ref(null);
const isOpen = ref(false);

const maxWidthClass = computed(() => {
  const classesMap = {
    full: 'max-w-[95vw] h-[92vh]',
    '5xl': 'max-w-5xl',
    '4xl': 'max-w-4xl',
    '3xl': 'max-w-3xl',
    '2xl': 'max-w-2xl',
    xl: 'max-w-xl',
    lg: 'max-w-lg',
    md: 'max-w-md',
    sm: 'max-w-sm',
  };

  return classesMap[props.width] ?? 'max-w-md';
});

const positionClass = computed(() =>
  props.position === 'top' ? 'dialog-position-top' : ''
);

// In full mode the dialog is a tall, near-fullscreen surface, so the inner form has to fill
// its height (the graph editor sizes itself against this box) and clip its own scrolling.
const formClass = computed(() =>
  props.width === 'full' ? 'h-full overflow-hidden' : 'h-auto overflow-visible'
);

// The default slot becomes a flex-filling region in full mode so a child can take the box's
// height. Outside full mode the wrapper uses `display: contents`, so it adds no layout box
// and leaves every other dialog exactly as it was.
const slotWrapperClass = computed(() =>
  props.width === 'full' ? 'flex flex-col min-h-0 grow' : 'contents'
);

// OnClickOutside renders its own wrapper element between the dialog and the form. In full
// mode that wrapper has to pass the dialog's height down, or the form cannot fill it.
const wrapperHeightClass = computed(() =>
  props.width === 'full' ? 'h-full' : ''
);

const open = () => {
  isOpen.value = true;
  dialogRef.value?.showModal();
};

const close = () => {
  emit('close');
  isOpen.value = false;
  dialogRef.value?.close();
};

const requestClose = () => {
  if (!props.disableClose) close();
};

const handleDialogCancel = event => {
  if (event.target !== dialogRef.value) return;

  event.preventDefault();
  requestClose();
};

// Only close if the close event originated from this dialog,
// not from a child dialog (e.g. ProseMirror prompt) bubbling up.
const handleDialogClose = e =>
  e.target === dialogRef.value && isOpen.value && close();

// Only close on click-outside if this dialog is the topmost one.
// If another dialog (e.g. ProseMirror prompt) is open on top, ignore.
const handleClickOutside = () => {
  const dialogs = document.querySelectorAll('dialog[open]');
  if (dialogs[dialogs.length - 1] === dialogRef.value) requestClose();
};

const confirm = () => {
  emit('confirm');
};

defineExpose({ open, close });
</script>

<template>
  <TeleportWithDirection to="body">
    <dialog
      ref="dialogRef"
      class="w-full transition-all duration-300 ease-in-out shadow-xl rounded-xl"
      :class="[
        maxWidthClass,
        positionClass,
        overflowYAuto ? 'overflow-y-auto' : 'overflow-visible',
      ]"
      @close.prevent="handleDialogClose"
      @cancel="handleDialogCancel"
    >
      <OnClickOutside :class="wrapperHeightClass" @trigger="handleClickOutside">
        <form
          ref="dialogContentRef"
          class="flex flex-col w-full gap-6 p-6 text-start align-middle transition-all duration-300 ease-in-out transform bg-n-alpha-3 backdrop-blur-[100px] shadow-xl rounded-xl"
          :class="formClass"
          @submit.prevent="confirm"
          @click.stop
        >
          <div class="flex flex-col gap-2">
            <div class="flex items-start justify-between gap-3">
              <h3
                v-if="title"
                class="text-base font-medium leading-6 text-n-slate-12"
              >
                {{ title }}
              </h3>
              <Button
                v-if="showCloseButton"
                icon="i-lucide-x"
                variant="ghost"
                color="slate"
                size="xs"
                type="button"
                class="shrink-0"
                :aria-label="t('DIALOG.BUTTONS.CLOSE')"
                :disabled="disableClose"
                @click="requestClose"
              />
            </div>
            <slot name="description">
              <p v-if="description" class="mb-0 text-sm text-n-slate-11">
                {{ description }}
              </p>
            </slot>
          </div>
          <div :class="slotWrapperClass">
            <slot v-if="isOpen" />
          </div>
          <!-- Dialog content will be injected here -->
          <slot name="footer">
            <div
              v-if="showCancelButton || showConfirmButton"
              class="flex items-center gap-3"
              :class="
                width === 'full'
                  ? 'justify-end ms-auto'
                  : 'justify-between w-full'
              "
            >
              <Button
                v-if="showCancelButton"
                variant="faded"
                color="slate"
                :label="cancelButtonLabel || t('DIALOG.BUTTONS.CANCEL')"
                :class="width === 'full' ? '' : 'w-full'"
                type="button"
                :disabled="disableClose"
                @click="requestClose"
              />
              <Button
                v-if="showConfirmButton"
                :color="type === 'edit' ? 'blue' : 'ruby'"
                :label="confirmButtonLabel || t('DIALOG.BUTTONS.CONFIRM')"
                :class="width === 'full' ? '' : 'w-full'"
                :is-loading="isLoading"
                :disabled="disableConfirmButton || isLoading"
                type="submit"
              />
            </div>
          </slot>
        </form>
      </OnClickOutside>
    </dialog>
  </TeleportWithDirection>
</template>

<style scoped>
dialog::backdrop {
  @apply bg-n-alpha-black1 backdrop-blur-[4px];
}

.dialog-position-top {
  margin-top: clamp(2rem, 5vh, 5rem);
  margin-bottom: auto;
}
</style>
