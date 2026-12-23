import { SETUP_GUIDE_SECTIONS, SETUP_GUIDE_STEP_IDS } from '../setupGuideSteps';
import { OPEN_NEW_QUERY_KEY } from 'dashboard/composables/useOpenNewFromQuery';

const stepById = id =>
  SETUP_GUIDE_SECTIONS.flatMap(section => section.steps).find(
    step => step.id === id
  );

describe('setupGuideSteps', () => {
  it('walks the admin through the workspace, selling first', () => {
    expect(SETUP_GUIDE_STEP_IDS).toEqual([
      'account',
      'inbox',
      'agents',
      'teams',
      'crm',
      'pix',
      'catalog',
      'finance',
      'calendar',
      'ai_agent',
      'canned',
      'labels',
      'automation',
      'helpcenter',
    ]);
  });

  it('keeps only the path to a first sale as essential', () => {
    const essentials = SETUP_GUIDE_SECTIONS.flatMap(section => section.steps)
      .filter(step => step.essential)
      .map(step => step.id);

    // Channels and the team are recommended, never required to sell.
    expect(essentials).toEqual(['account', 'crm', 'pix']);
    expect(stepById('pix')).toMatchObject({
      routeName: 'pix_index',
      detect: 'pixReceiver',
    });
  });

  it('sends steps with a dedicated create screen straight to it', () => {
    expect(stepById('inbox').openRouteName).toBe('settings_inbox_new');
    expect(stepById('teams').openRouteName).toBe('settings_teams_new');
    expect(stepById('helpcenter').openRouteName).toBe('portals_new');
    expect(stepById('crm').openRouteName).toBe('crm_settings_index');
  });

  it('asks list screens to open their create dialog for pending steps', () => {
    const stepsWithInlineCreate = [
      'agents',
      'canned',
      'labels',
      'automation',
      'crm',
      'catalog',
      'finance',
      'calendar',
    ];

    stepsWithInlineCreate.forEach(id => {
      expect(stepById(id).openQuery).toEqual({ [OPEN_NEW_QUERY_KEY]: '1' });
    });
  });

  it('keeps a working screen to open once the step is done', () => {
    SETUP_GUIDE_SECTIONS.flatMap(section => section.steps).forEach(step => {
      expect(step.routeName).toBeTruthy();
    });
  });
});
