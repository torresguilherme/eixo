import QRCode from 'qrcode';

// Renders the Pix BR Code as a QR image on the public charge page. The code is
// read from a data attribute so the page stays a dependency-free HTML document
// and the copia-e-cola keeps working when JavaScript is unavailable.
const target = document.getElementById('pix-qr-code');

if (target) {
  const { pixCode } = target.dataset;

  QRCode.toDataURL(pixCode, { margin: 1, width: 220 })
    .then(dataUrl => {
      target.src = dataUrl;
      target.hidden = false;
    })
    .catch(() => {
      target.hidden = true;
    });
}
