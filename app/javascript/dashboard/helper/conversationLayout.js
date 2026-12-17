import { computed, ref } from 'vue';

// O texto da conversa nunca fica mais estreito que isto quando a tela comporta.
// Abaixo disso a lista vira uma tela própria e o painel do contato passa a abrir
// por cima da conversa, em vez de dividir a largura com ela.
export const MIN_CONVERSATION_WIDTH = 480;
const MOBILE_BREAKPOINT = 768;

// Espelham as larguras de ChatList (w-[340px] 2xl:w-[412px]) e de
// ConversationSidebar (288px, 320px a partir de 1440px, 360px em 2xl).
export const listWidthFor = windowWidth => (windowWidth >= 1536 ? 412 : 340);
export const panelWidthFor = windowWidth => {
  if (windowWidth >= 1536) return 360;
  if (windowWidth >= 1440) return 320;
  return 288;
};

export const resolveConversationLayout = ({
  availableWidth,
  windowWidth,
  prefersExpanded = false,
}) => {
  const listFits =
    availableWidth - listWidthFor(windowWidth) >= MIN_CONVERSATION_WIDTH;
  const expanded = prefersExpanded || !listFits;
  const besideConversation = expanded ? 0 : listWidthFor(windowWidth);
  const panelDocks =
    windowWidth >= MOBILE_BREAKPOINT &&
    availableWidth - besideConversation - panelWidthFor(windowWidth) >=
      MIN_CONVERSATION_WIDTH;
  return { listFits, expanded, panelDocks };
};

// Medida da área de conversas, informada pela tela de conversas enquanto está
// aberta. Fora dela vale Infinity, e nada muda no layout de quem consulta.
const area = ref({ availableWidth: Infinity, windowWidth: Infinity });

export const setConversationArea = (availableWidth, windowWidth) => {
  area.value = { availableWidth, windowWidth };
};

export const resetConversationArea = () => {
  area.value = { availableWidth: Infinity, windowWidth: Infinity };
};

export const conversationArea = computed(() => area.value);

export const conversationListFits = computed(
  () => resolveConversationLayout(area.value).listFits
);
