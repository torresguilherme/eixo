import { mount } from '@vue/test-utils';
import { withFullI18n } from 'test-i18n';
import SessionLimitOverlay from '../SessionLimitOverlay.vue';

withFullI18n('pt_BR');

const sessions = [
  {
    id: 1,
    browser_name: 'Chrome',
    platform_name: 'Windows',
    created_at: '2026-12-22T15:33:00Z',
  },
  { id: 2, browser_name: 'Unknown', platform_name: '', created_at: null },
];

describe('SessionLimitOverlay', () => {
  it('describes each session in the interface language', () => {
    const wrapper = mount(SessionLimitOverlay, { props: { sessions } });
    const text = wrapper.text();

    expect(text).toContain('Chrome no Windows');
    expect(text).toContain('Dispositivo desconhecido');
    expect(text).toContain('dezembro de 2026');
    expect(text).not.toContain('December');
    expect(text).not.toContain(' on ');
  });
});
