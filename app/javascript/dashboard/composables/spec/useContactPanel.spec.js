import { ref } from 'vue';
import { useContactPanel } from 'dashboard/composables/useContactPanel';
import { useUISettings } from 'dashboard/composables/useUISettings';
import {
  resetConversationArea,
  setConversationArea,
} from 'dashboard/helper/conversationLayout';

const mockDispatch = vi.fn();
const settings = ref({});

vi.mock('dashboard/composables/store', () => ({
  useStoreGetters: () => ({ getUISettings: settings }),
  useStore: () => ({ dispatch: mockDispatch }),
}));

const savedPanelState = () =>
  mockDispatch.mock.calls.map(([, payload]) => payload.uiSettings);

describe('useContactPanel', () => {
  beforeEach(() => {
    mockDispatch.mockClear();
    settings.value = { is_contact_sidebar_open: true };
    useContactPanel().closeOverlay();
  });

  afterEach(() => resetConversationArea());

  it('follows the saved preference when the panel fits beside the conversation', () => {
    setConversationArea(1240, 1440);
    const panel = useContactPanel();

    expect(panel.isDocked.value).toBe(true);
    expect(panel.isOpen.value).toBe(true);

    panel.toggle();
    expect(savedPanelState()).toEqual([
      expect.objectContaining({
        is_contact_sidebar_open: false,
        is_copilot_panel_open: false,
      }),
    ]);
  });

  it('starts closed over the conversation even if it is open on desktop', () => {
    setConversationArea(390, 390);
    const panel = useContactPanel();

    expect(panel.isDocked.value).toBe(false);
    expect(panel.isOpen.value).toBe(false);
  });

  it('opens and closes over the conversation without touching the saved preference', () => {
    setConversationArea(824, 1024);
    const panel = useContactPanel();

    panel.toggle();
    expect(panel.isOpen.value).toBe(true);
    panel.close();
    expect(panel.isOpen.value).toBe(false);
    expect(mockDispatch).not.toHaveBeenCalled();
  });

  it('shows the list as its own screen when the conversation would be too narrow', () => {
    settings.value = { conversation_display_type: 'condensed' };
    setConversationArea(600, 800);

    expect(useUISettings().isOnExpandedLayout.value).toBe(true);
    expect(mockDispatch).not.toHaveBeenCalled();
  });
});
