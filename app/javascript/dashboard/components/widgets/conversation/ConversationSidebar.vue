<script setup>
import { nextTick, onBeforeUnmount, onMounted, ref } from 'vue';
import { useEventListener } from '@vueuse/core';
import ContactPanel from 'dashboard/routes/dashboard/conversation/ContactPanel.vue';
import { useContactPanel } from 'dashboard/composables/useContactPanel';
import { vOnClickOutside } from '@vueuse/components';

defineProps({
  currentChat: {
    required: true,
    type: Object,
  },
});

// Ao lado da conversa quando há largura; senão, por cima dela, com fundo
// escurecido, Esc para fechar e o foco devolvido a quem abriu.
const { isDocked, close } = useContactPanel();

const panel = ref(null);
let returnFocusTo = null;

const closeOverlay = () => {
  if (!isDocked.value) close();
};

useEventListener(document, 'keydown', event => {
  if (event.key !== 'Escape' || isDocked.value) return;
  event.stopPropagation();
  close();
});

onMounted(async () => {
  if (isDocked.value) return;
  returnFocusTo = document.activeElement;
  await nextTick();
  panel.value
    ?.querySelector('button, [href], input, select, textarea')
    ?.focus({ preventScroll: true });
});

onBeforeUnmount(() => {
  if (returnFocusTo?.isConnected) returnFocusTo.focus({ preventScroll: true });
});
</script>

<template>
  <div
    v-if="!isDocked"
    class="fixed inset-0 z-30 bg-modal-backdrop-light dark:bg-modal-backdrop-dark"
    :class="$style.scrim"
    aria-hidden="true"
  />
  <div
    ref="panel"
    v-on-click-outside="[
      closeOverlay,
      {
        ignore: [
          'dialog.ProseMirror-prompt-backdrop',
          '[data-popover-content]',
          '[data-popover-backdrop]',
        ],
      },
    ]"
    class="bg-n-surface-2 h-full overflow-hidden flex flex-col"
    :class="
      isDocked
        ? 'static w-[288px] min-w-[288px] min-[1440px]:w-[320px] min-[1440px]:min-w-[320px] 2xl:w-[360px] 2xl:min-w-[360px] ltr:border-l rtl:border-r border-n-weak'
        : 'fixed top-0 z-40 w-full max-w-sm ltr:right-0 rtl:left-0 shadow-lg ltr:border-l rtl:border-r border-n-weak ' +
          $style.overlay
    "
    :role="isDocked ? undefined : 'dialog'"
    :aria-modal="isDocked ? undefined : 'true'"
    :aria-label="$t('CONVERSATION.SIDEBAR.CONTACT')"
  >
    <div class="flex flex-1 overflow-auto">
      <ContactPanel
        :conversation-id="currentChat.id"
        :inbox-id="currentChat.inbox_id"
      />
    </div>
  </div>
</template>

<style module>
/* Entra deslizando da borda, rápido e sem quicar; sem movimento quando a
   pessoa pede menos animação. */
@media (prefers-reduced-motion: no-preference) {
  .overlay {
    animation: panel-in 200ms cubic-bezier(0.23, 1, 0.32, 1);
  }

  .overlay:dir(rtl) {
    animation-name: panel-in-rtl;
  }

  .scrim {
    animation: fade-in 150ms ease-out;
  }
}

@keyframes panel-in {
  from {
    transform: translateX(100%);
  }
}

@keyframes panel-in-rtl {
  from {
    transform: translateX(-100%);
  }
}

@keyframes fade-in {
  from {
    opacity: 0;
  }
}
</style>
