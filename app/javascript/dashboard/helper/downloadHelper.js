import fromUnixTime from 'date-fns/fromUnixTime';
import format from 'date-fns/format';

// Mirrors SpreadsheetFormat: in Brazil the spreadsheet expects semicolons.
export const csvSeparator = locale => (locale === 'pt_BR' ? ';' : ',');

export const downloadCsvFile = (fileName, content) => {
  const contentType = 'data:text/csv;charset=utf-8;';
  // The mark at the start makes Excel read the accents.
  const blob = new Blob(['\uFEFF', content], { type: contentType });
  const url = URL.createObjectURL(blob);

  const link = document.createElement('a');
  link.setAttribute('download', fileName);
  link.setAttribute('href', url);
  link.click();
  return link;
};

// Saves a response returned as a Blob (CSV/PDF exported by the API) using the
// server-provided filename.
export const downloadBlobFile = (fileName, blob) => {
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.setAttribute('download', fileName);
  link.setAttribute('href', url);
  link.click();
  URL.revokeObjectURL(url);
  return link;
};

export const generateFileName = ({ type, to, businessHours = false }) => {
  let name = `${type}-report-${format(fromUnixTime(to), 'dd-MM-yyyy')}`;
  if (businessHours) {
    name = `${name}-business-hours`;
  }
  return `${name}.csv`;
};
