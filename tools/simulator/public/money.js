globalThis.simMoney = (() => {
  let settings = null;

  function use(next) {
    if (!next || JSON.stringify(next) === JSON.stringify(settings)) return false;
    settings = next;
    if (typeof document !== 'undefined') {
      document.querySelectorAll('[data-money-units]').forEach((el) => {
        const minor = units(Number(el.dataset.moneyUnits));
        el.dataset.moneyMinor = String(minor);
        if (el instanceof HTMLInputElement) el.value = format(minor);
        else el.textContent = format(minor);
      });
    }
    return true;
  }

  function units(count) {
    return settings ? Math.round(settings.quickCashMinor[0] * count) : 0;
  }

  function format(minor) {
    if (!settings) return '-';
    const { symbol, decimalDigits, groupSeparator, decimalSeparator } = settings.currency;
    const digits = String(Math.max(0, Math.round(Number(minor) || 0))).padStart(decimalDigits + 1, '0');
    const split = digits.length - decimalDigits;
    const major = digits.slice(0, split).replace(/\B(?=(\d{3})+(?!\d))/g, groupSeparator);
    const fraction = decimalDigits > 0 ? decimalSeparator + digits.slice(split) : '';
    return `${symbol}${/[\p{L}.]$/u.test(symbol) ? ' ' : ''}${major}${fraction}`;
  }

  function parse(text) {
    if (!settings) return 0;
    const { decimalDigits, decimalSeparator } = settings.currency;
    const [major, fraction = ''] = String(text || '')
      .replace(settings.currency.symbol, '')
      .split(decimalDigits > 0 ? decimalSeparator : '\n');
    const paddedFraction = fraction.replace(/\D/g, '').padEnd(decimalDigits, '0').slice(0, decimalDigits);
    return Number(major.replace(/\D/g, '') + paddedFraction) || 0;
  }

  function fromMajor(value) {
    return settings ? Math.round(Number(value) * 10 ** settings.currency.decimalDigits) || 0 : 0;
  }

  return { use, units, format, parse, fromMajor };
})();
