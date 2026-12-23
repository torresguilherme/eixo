// Mirrors DataImports::Csv::Dialect: how the file was saved. Excel in Brazil writes
// Windows-1252 text separated by semicolons. The server reads the whole file to decide; the
// preview shows only the first rows, so a sample is enough here.
const SAMPLE_BYTES = 256 * 1024;
const SEPARATORS = [',', ';', '\t'];

const readBytes = blob =>
  new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(new Uint8Array(reader.result));
    reader.onerror = () => reject(reader.error);
    reader.readAsArrayBuffer(blob);
  });

const decode = bytes => {
  try {
    // `stream` accepts a character cut at the end of the sample.
    const text = new TextDecoder('utf-8', { fatal: true }).decode(bytes, {
      stream: true,
    });
    return { encoding: 'UTF-8', text };
  } catch {
    const text = new TextDecoder('windows-1252').decode(bytes);
    return { encoding: 'windows-1252', text };
  }
};

const separatorOf = headerLine => {
  const names = headerLine.replace(/"[^"]*"/g, '');
  const counts = SEPARATORS.map(separator => names.split(separator).length);
  return SEPARATORS[counts.indexOf(Math.max(...counts))];
};

export const csvDialect = async file => {
  const { encoding, text } = decode(
    await readBytes(file.slice(0, SAMPLE_BYTES))
  );
  return { encoding, delimiter: separatorOf(text.split('\n')[0]) };
};
