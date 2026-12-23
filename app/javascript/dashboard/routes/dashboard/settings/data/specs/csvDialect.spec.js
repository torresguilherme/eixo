import { csvDialect } from '../csvDialect';

const latin1 = text =>
  new File([Uint8Array.from(text, char => char.charCodeAt(0))], 'c.csv');

describe('csvDialect', () => {
  it('recognizes a spreadsheet saved by Excel in Brazil', async () => {
    expect(await csvDialect(latin1('nome;cidade\nJo\xe3o;Recife'))).toEqual({
      encoding: 'windows-1252',
      delimiter: ';',
    });
  });

  it('reads UTF-8, quoted names and a single column as commas', async () => {
    const utf8 = { encoding: 'UTF-8', delimiter: ',' };
    expect(await csvDialect(new File(['nome\nJoão'], 'c.csv'))).toEqual(utf8);
    expect(await csvDialect(new File(['"a;b;c",d\n1,2'], 'c.csv'))).toEqual(
      utf8
    );
  });
});
