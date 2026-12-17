import {
  MIN_CONVERSATION_WIDTH,
  conversationListFits,
  resetConversationArea,
  resolveConversationLayout,
  setConversationArea,
} from '../conversationLayout';

// A área disponível é a janela menos o menu lateral (200px por padrão).
const layoutAt = (windowWidth, menu = 200, prefersExpanded = false) =>
  resolveConversationLayout({
    availableWidth: windowWidth - menu,
    windowWidth,
    prefersExpanded,
  });

describe('resolveConversationLayout', () => {
  it('keeps list, conversation and panel side by side on a wide screen', () => {
    expect(layoutAt(1440)).toEqual({
      listFits: true,
      expanded: false,
      panelDocks: true,
    });
    expect(layoutAt(1920).panelDocks).toBe(true);
  });

  it('opens the panel over the conversation at 1024px instead of squeezing it', () => {
    // 1024 - 200 (menu) - 340 (lista) = 484px de conversa: a lista cabe,
    // o painel de 288px não.
    expect(layoutAt(1024)).toEqual({
      listFits: true,
      expanded: false,
      panelDocks: false,
    });
  });

  it('docks the panel once the conversation keeps the minimum width', () => {
    // 1366 - 200 - 340 - 288 = 538px de conversa.
    expect(layoutAt(1366).panelDocks).toBe(true);
    // Em 1280px, com o menu aberto, sobrariam 452px: o painel abre por cima.
    expect(1280 - 200 - 340 - 288).toBeLessThan(MIN_CONVERSATION_WIDTH);
    expect(layoutAt(1280).panelDocks).toBe(false);
    // Com o menu recolhido (56px), cabe ao lado.
    expect(layoutAt(1280, 56).panelDocks).toBe(true);
  });

  it('turns the list into its own screen when it leaves no room for the conversation', () => {
    expect(layoutAt(800)).toMatchObject({ listFits: false, expanded: true });
  });

  it('always uses the overlay on phones', () => {
    expect(layoutAt(390, 0)).toEqual({
      listFits: false,
      expanded: true,
      panelDocks: false,
    });
  });

  it('honours the saved expanded preference on wide screens', () => {
    expect(layoutAt(1440, 200, true)).toEqual({
      listFits: true,
      expanded: true,
      panelDocks: true,
    });
  });

  it('accounts for a wider menu chosen by the person', () => {
    expect(layoutAt(1366, 320).panelDocks).toBe(false);
  });
});

describe('conversation area state', () => {
  afterEach(() => resetConversationArea());

  it('changes nothing outside the conversation screen', () => {
    expect(conversationListFits.value).toBe(true);
  });

  it('follows the measured area', () => {
    setConversationArea(600, 800);
    expect(conversationListFits.value).toBe(false);
    resetConversationArea();
    expect(conversationListFits.value).toBe(true);
  });
});
