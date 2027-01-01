import crypto from 'node:crypto';

const BASIS_POINTS = 10000;

function commissionFor(amountMinor, basisPoints) {
  return Math.floor((amountMinor * basisPoints + BASIS_POINTS / 2) / BASIS_POINTS);
}

function refusal(statusCode, errorCode, errorMessage) {
  return { statusCode, body: { errorCode, errorMessage } };
}

function isPositiveInteger(value) {
  return Number.isSafeInteger(value) && value > 0;
}

function text(value) {
  return typeof value === 'string' ? value.trim() : '';
}

function parseItems(items) {
  if (!Array.isArray(items) || items.length === 0) return null;
  const parsed = items.map((item) => ({
    sku: text(item?.sku),
    name: text(item?.name),
    unitPriceMinor: item?.unitPriceMinor,
    quantity: item?.quantity,
  }));
  const isValid = parsed.every(
    (item) =>
      item.sku &&
      item.name &&
      Number.isSafeInteger(item.unitPriceMinor) &&
      item.unitPriceMinor >= 0 &&
      isPositiveInteger(item.quantity),
  );
  return isValid ? parsed : null;
}

export class ResellerDesk {
  constructor({ bookings, findPayment, createBookingCode, now = Date.now }) {
    this.bookings = bookings;
    this.findPayment = findPayment;
    this.createBookingCode = createBookingCode;
    this.now = now;
    this.load([]);
  }

  load(accounts) {
    this.accounts = new Map(accounts.map((account) => [account.id, account]));
    this.sessions = new Map();
    this.salesByPayment = new Map();
    this.refundKeys = new Set();
  }

  signIn({ resellerCode, pin } = {}) {
    const code = text(resellerCode).toUpperCase();
    const account = [...this.accounts.values()].find((entry) => entry.code === code);
    const digest = crypto.createHash('sha256').update(`${account?.id}:${pin}`).digest('hex');
    if (!account || digest !== account.pinHash) {
      return refusal(401, 'RESELLER_SIGN_IN_REFUSED', 'The reseller code or PIN is not correct.');
    }
    const accessToken = crypto.randomUUID();
    this.sessions.set(accessToken, account.id);
    return {
      statusCode: 201,
      body: {
        accessToken,
        resellerId: account.id,
        displayName: account.displayName,
        shortName: account.shortName,
      },
    };
  }

  createBooking(request = {}) {
    const account = this.accounts.get(request.resellerId);
    const payment = this.findPayment(request.gatewayIntentId);
    if (!account || payment?.resellerId !== account.id || payment.orderId !== request.orderId) {
      return refusal(403, 'RESELLER_PAYMENT_MISMATCH', 'This payment does not belong to the sale.');
    }
    const existing = this.salesByPayment.get(payment.gatewayIntentId);
    if (existing) {
      return { statusCode: 200, body: this.bookings().get(existing.bookingCode) };
    }
    if (payment.state !== 'PAID') {
      return refusal(409, 'PAYMENT_NOT_COMPLETE', 'The customer has not finished paying.');
    }
    const guestName = text(request.guestName);
    const scheduledTimeLabel = text(request.scheduledTimeLabel);
    const items = parseItems(request.items);
    if (!guestName || !scheduledTimeLabel || !isPositiveInteger(request.scheduledAtMs) || !items) {
      return refusal(400, 'BOOKING_INCOMPLETE', 'The booking needs a name, a time and items.');
    }
    const booking = {
      bookingCode: this.createBookingCode(),
      guestName,
      totalAmountMinor: payment.amountMinor,
      paidAmountMinor: payment.amountMinor,
      remainingBalanceMinor: 0,
      status: 'paid',
      items,
      scheduledTimeLabel,
      scheduledAtMs: request.scheduledAtMs,
      notes: text(request.notes) || null,
    };
    this.bookings().set(booking.bookingCode, booking);
    this.salesByPayment.set(payment.gatewayIntentId, {
      resellerId: account.id,
      bookingCode: booking.bookingCode,
      guestName,
      scheduledTimeLabel,
      soldAtMs: this.now(),
      amountMinor: payment.amountMinor,
      refundedMinor: 0,
      commissionBasisPoints: account.commissionBasisPoints,
    });
    return { statusCode: 201, body: booking, isNew: true };
  }

  recordRefund({ gatewayIntentId, amountMinor, requestKey }) {
    const sale = this.salesByPayment.get(gatewayIntentId);
    if (!sale || (requestKey && this.refundKeys.has(requestKey))) return false;
    if (requestKey) this.refundKeys.add(requestKey);
    const remaining = sale.amountMinor - sale.refundedMinor;
    sale.refundedMinor += Math.min(remaining, isPositiveInteger(amountMinor) ? amountMinor : remaining);
    const booking = this.bookings().get(sale.bookingCode);
    if (sale.refundedMinor === sale.amountMinor && booking && booking.status !== 'checked_in') {
      this.bookings().set(sale.bookingCode, { ...booking, status: 'cancelled' });
    }
    return true;
  }

  listSales({ resellerId, accessToken }) {
    const signedInId = this.sessions.get(accessToken);
    if (!signedInId) {
      return refusal(401, 'RESELLER_SIGN_IN_REQUIRED', 'Sign in again to see your sales.');
    }
    if (signedInId !== resellerId) {
      return refusal(403, 'RESELLER_SALES_FORBIDDEN', 'You can only see your own sales.');
    }
    const sales = [...this.salesByPayment.values()]
      .filter((sale) => sale.resellerId === resellerId)
      .reverse()
      .map((sale) => this.#describe(sale));
    const today = new Date(this.now()).toDateString();
    const todaySales = sales.filter((sale) => new Date(sale.soldAtMs).toDateString() === today);
    const sum = (pick) => todaySales.reduce((total, sale) => total + pick(sale), 0);
    return {
      statusCode: 200,
      body: {
        todaySalesMinor: sum((sale) => sale.amountMinor - sale.refundedMinor),
        todayCommissionMinor: sum((sale) => sale.commissionMinor - sale.commissionReversedMinor),
        sales,
      },
    };
  }

  #describe({ resellerId: _, commissionBasisPoints, ...sale }) {
    const commissionMinor = commissionFor(sale.amountMinor, commissionBasisPoints);
    const keptMinor = commissionFor(sale.amountMinor - sale.refundedMinor, commissionBasisPoints);
    const isRefunded = sale.refundedMinor === sale.amountMinor;
    return {
      ...sale,
      commissionMinor,
      commissionReversedMinor: commissionMinor - keptMinor,
      status: isRefunded ? 'refunded' : sale.refundedMinor > 0 ? 'partially_refunded' : 'paid',
    };
  }
}
