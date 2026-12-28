import {
  HOSTED_DEMO_DATA_ROUTE,
  canOpenDemoRoute,
  demoDaysRemaining,
} from './useHostedDemo';

describe('Hosted demo workspace', () => {
  it('keeps exports reachable only in the active and export-only periods', () => {
    expect(canOpenDemoRoute('active', 'eixo_home')).toBe(true);
    expect(canOpenDemoRoute('export_only', 'eixo_home')).toBe(false);
    expect(canOpenDemoRoute('export_only', 'settings_data_export_show')).toBe(
      true
    );
    expect(canOpenDemoRoute('expired', 'settings_data_export_show')).toBe(
      false
    );
    expect(canOpenDemoRoute('expired', HOSTED_DEMO_DATA_ROUTE)).toBe(true);
    expect(canOpenDemoRoute(undefined, 'eixo_home')).toBe(true);
  });

  it('counts remaining days using server time and rounds up partial days', () => {
    expect(
      demoDaysRemaining({
        expires_at: '2026-12-30T15:00:00Z',
        server_time: '2026-12-29T14:00:00Z',
      })
    ).toBe(2);
  });
});
