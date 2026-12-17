import { useRevealErrors } from '../useRevealErrors';

describe('useRevealErrors', () => {
  it('hides an error until the field is touched', () => {
    const { reveal, touch } = useRevealErrors();
    expect(reveal('title', 'Obrigatório')).toBe('');
    touch('title');
    expect(reveal('title', 'Obrigatório')).toBe('Obrigatório');
  });

  it('shows every error after a submit attempt, and hides them on reset', () => {
    const { reveal, attempt, reset } = useRevealErrors();
    attempt();
    expect(reveal('amount', 'Inválido')).toBe('Inválido');
    reset();
    expect(reveal('amount', 'Inválido')).toBe('');
  });
});
