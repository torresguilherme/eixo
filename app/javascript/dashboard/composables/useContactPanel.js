import { computed, ref } from 'vue';
import { useUISettings } from 'dashboard/composables/useUISettings';
import {
  conversationArea,
  resolveConversationLayout,
} from 'dashboard/helper/conversationLayout';

// Aberto por cima da conversa só nesta sessão: não mexe na preferência salva,
// que continua valendo para quando a tela comporta o painel ao lado.
const overlayOpen = ref(false);

export function useContactPanel() {
  const { uiSettings, updateUISettings, isOnExpandedLayout } = useUISettings();

  const isDocked = computed(
    () =>
      resolveConversationLayout({
        ...conversationArea.value,
        prefersExpanded: isOnExpandedLayout.value,
      }).panelDocks
  );

  const isOpen = computed(() =>
    isDocked.value
      ? !!uiSettings.value.is_contact_sidebar_open
      : overlayOpen.value
  );

  const close = () => {
    if (isDocked.value) {
      updateUISettings({
        is_contact_sidebar_open: false,
        is_copilot_panel_open: false,
      });
    } else {
      overlayOpen.value = false;
    }
  };

  const toggle = () => {
    if (isDocked.value) {
      updateUISettings({
        is_contact_sidebar_open: !uiSettings.value.is_contact_sidebar_open,
        is_copilot_panel_open: false,
      });
    } else {
      overlayOpen.value = !overlayOpen.value;
    }
  };

  const closeOverlay = () => {
    overlayOpen.value = false;
  };

  return { isDocked, isOpen, toggle, close, closeOverlay };
}
