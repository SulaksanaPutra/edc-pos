const MAX_NAME_LENGTH = 25;
const MERCHANT_PAN = '936009143000000001';

function field(tag, value) {
  const length = String(Buffer.byteLength(value)).padStart(2, '0');
  return `${tag}${length}${value}`;
}

function checksum(text) {
  let crc = 0xffff;
  for (const byte of Buffer.from(text)) {
    crc ^= byte << 8;
    for (let bit = 0; bit < 8; bit += 1) {
      crc = (crc & 0x8000 ? (crc << 1) ^ 0x1021 : crc << 1) & 0xffff;
    }
  }
  return crc.toString(16).toUpperCase().padStart(4, '0');
}

function toMajor(amountMinor, decimalDigits) {
  const digits = String(amountMinor).padStart(decimalDigits + 1, '0');
  const split = digits.length - decimalDigits;
  return decimalDigits > 0 ? `${digits.slice(0, split)}.${digits.slice(split)}` : digits;
}

export function buildQrisPayload({ storeConfig, intentId, orderId, amountMinor }) {
  const { currency } = storeConfig.moneySettings;
  const text = [
    field('00', '01'),
    field('01', '12'),
    field(
      '26',
      field('00', 'ID.CO.QRIS.WWW') + field('01', MERCHANT_PAN) + field('02', intentId) + field('03', 'UMI'),
    ),
    field('52', '5812'),
    field('53', currency.numericCode),
    field('54', toMajor(amountMinor, currency.decimalDigits)),
    field('58', 'ID'),
    field('59', storeConfig.storeName.slice(0, MAX_NAME_LENGTH)),
    field('60', 'Denpasar'),
    field('62', field('01', String(orderId).slice(0, MAX_NAME_LENGTH))),
    '6304',
  ].join('');
  return text + checksum(text);
}
