import { suggestionList } from '../suggestions';

describe('suggestionList', () => {
  const t = () => 'Preço| Sem resposta |Prazo';

  it('splits the locale list', () => {
    expect(suggestionList(t, 'X')).toEqual(['Preço', 'Sem resposta', 'Prazo']);
  });

  it('leaves out values already in use, ignoring case', () => {
    expect(suggestionList(t, 'X', ['preço', 'Prazo '])).toEqual([
      'Sem resposta',
    ]);
  });
});
