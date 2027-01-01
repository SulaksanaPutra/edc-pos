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

function parseDetails(request) {
  const guestName = text(request.guestName);
  const scheduledTimeLabel = text(request.scheduledTimeLabel);
  const items = parseItems(request.items);
  const isComplete =
    guestName &&
    scheduledTimeLabel &&
    items &&
    isPositiveInteger(request.scheduledAtMs) &&
    isPositiveInteger(request.totalAmountMinor);
  return isComplete
    ? {
        guestName,
        totalAmountMinor: request.totalAmountMinor,
        items,
        scheduledTimeLabel,
        scheduledAtMs: request.scheduledAtMs,
        notes: text(request.notes) || null,
      }
    : null;
}

function incompleteBooking() {
  return refusal(400, 'BOOKING_INCOMPLETE', 'The booking needs a name, a time, items and a total.');
}

function saleDetails({ guestName, scheduledTimeLabel, totalAmountMinor }) {
  return { guestName, scheduledTimeLabel, amountMinor: totalAmountMinor };
}

function dueNowFor({ paymentPlan, dueNowMinor }, totalMinor) {
  if (paymentPlan === 'full') return totalMinor;
  const isPart =
    paymentPlan === 'partial' && isPositiveInteger(dueNowMinor) && dueNowMinor < totalMinor;
  return isPart ? dueNowMinor : null;
}

function paidBy(payments) {
  return payments.reduce((total, payment) => total + payment.amountMinor, 0);
}

function keptFrom(payments) {
  return payments.reduce((total, payment) => total + payment.amountMinor - payment.refundedMinor, 0);
}

function statusOf({ amountMinor, paidAmountMinor, keptMinor }) {
  if (paidAmountMinor === 0) return 'unpaid';
  if (keptMinor === 0) return 'refunded';
  if (keptMinor < paidAmountMinor) return 'partially_refunded';
  return paidAmountMinor < amountMinor ? 'partly_paid' : 'paid';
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
    this.sales = new Map();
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

  createBooking(request = {}, accessToken = '') {
    return request.paymentPlan === 'at_check_in'
      ? this.#createUnpaidBooking(request, accessToken)
      : this.#createPaidBooking(request);
  }

  #createPaidBooking(request) {
    const account = this.accounts.get(request.resellerId);
    const payment = this.findPayment(request.gatewayIntentId);
    if (!account || payment?.resellerId !== account.id || payment.orderId !== request.orderId) {
      return refusal(403, 'RESELLER_PAYMENT_MISMATCH', 'This payment does not belong to the sale.');
    }
    const existing = this.sales.get(payment.gatewayIntentId);
    if (existing) {
      return { statusCode: 200, body: this.bookings().get(existing.bookingCode) };
    }
    if (payment.state !== 'PAID') {
      return refusal(409, 'PAYMENT_NOT_COMPLETE', 'The customer has not finished paying.');
    }
    const details = parseDetails(request);
    if (!details) return incompleteBooking();
    if (payment.amountMinor !== dueNowFor(request, details.totalAmountMinor)) {
      return refusal(409, 'PAYMENT_AMOUNT_MISMATCH', 'The payment does not match the booking.');
    }
    const soldAtMs = this.now();
    return this.#saveNewSale(payment.gatewayIntentId, account, details, {
      soldAtMs,
      payments: [
        {
          orderId: payment.orderId,
          amountMinor: payment.amountMinor,
          refundedMinor: 0,
          paidAtMs: soldAtMs,
        },
      ],
    });
  }

  #createUnpaidBooking(request, accessToken) {
    const account = this.accounts.get(this.sessions.get(accessToken));
    if (!account) {
      return refusal(401, 'RESELLER_SIGN_IN_REQUIRED', 'Sign in again to create this booking.');
    }
    const requestId = text(request.requestId);
    const details = parseDetails(request);
    if (!details || !requestId) return incompleteBooking();
    const saleKey = `${account.id}:${requestId}`;
    const existing = this.sales.get(saleKey);
    if (!existing) {
      return this.#saveNewSale(saleKey, account, details, {
        soldAtMs: this.now(),
        payments: [],
      });
    }
    const booking = this.bookings().get(existing.bookingCode);
    if (booking?.status !== 'pending_payment') return { statusCode: 200, body: booking };
    const updated = { ...booking, ...details, remainingBalanceMinor: details.totalAmountMinor };
    this.bookings().set(booking.bookingCode, updated);
    Object.assign(existing, saleDetails(details));
    return { statusCode: 200, body: updated, isChanged: true };
  }

  #saveNewSale(saleKey, account, details, { soldAtMs, payments }) {
    const paidAmountMinor = paidBy(payments);
    const remainingBalanceMinor = details.totalAmountMinor - paidAmountMinor;
    const booking = {
      bookingCode: this.createBookingCode(),
      ...details,
      paidAmountMinor,
      remainingBalanceMinor,
      status:
        remainingBalanceMinor === 0
          ? 'paid'
          : paidAmountMinor > 0
            ? 'deposit_paid'
            : 'pending_payment',
    };
    this.bookings().set(booking.bookingCode, booking);
    this.sales.set(saleKey, {
      resellerId: account.id,
      bookingCode: booking.bookingCode,
      ...saleDetails(details),
      soldAtMs,
      payments,
      commissionBasisPoints: account.commissionBasisPoints,
    });
    return { statusCode: 201, body: booking, isChanged: true };
  }

  recordCheckIn({ bookingCode, orderId }) {
    const sale = [...this.sales.values()].find((entry) => entry.bookingCode === bookingCode);
    const balanceMinor = sale ? sale.amountMinor - paidBy(sale.payments) : 0;
    if (balanceMinor > 0) {
      sale.payments.push({
        orderId: orderId || null,
        amountMinor: balanceMinor,
        refundedMinor: 0,
        paidAtMs: this.now(),
      });
    }
  }

  recordRefund({ gatewayIntentId, amountMinor, requestKey }) {
    const orderId = this.findPayment(gatewayIntentId)?.orderId;
    const sale = [...this.sales.values()].find((entry) =>
      entry.payments.some((payment) => orderId && payment.orderId === orderId),
    );
    if (!sale || (requestKey && this.refundKeys.has(requestKey))) return false;
    if (requestKey) this.refundKeys.add(requestKey);
    const payment = sale.payments.find((entry) => entry.orderId === orderId);
    const remaining = payment.amountMinor - payment.refundedMinor;
    payment.refundedMinor += Math.min(
      remaining,
      isPositiveInteger(amountMinor) ? amountMinor : remaining,
    );
    const booking = this.bookings().get(sale.bookingCode);
    if (keptFrom(sale.payments) === 0 && booking && booking.status !== 'checked_in') {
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
    const ownSales = [...this.sales.values()].filter((sale) => sale.resellerId === resellerId);
    const today = new Date(this.now()).toDateString();
    const isToday = (payment) => new Date(payment.paidAtMs).toDateString() === today;
    const sum = (pick) => ownSales.reduce((total, sale) => total + pick(sale), 0);
    return {
      statusCode: 200,
      body: {
        todaySalesMinor: sum((sale) => keptFrom(sale.payments.filter(isToday))),
        todayCommissionMinor: sum(
          ({ payments, commissionBasisPoints }) =>
            commissionFor(keptFrom(payments), commissionBasisPoints) -
            commissionFor(
              keptFrom(payments.filter((payment) => !isToday(payment))),
              commissionBasisPoints,
            ),
        ),
        sales: ownSales.reverse().map((sale) => this.#describe(sale)),
      },
    };
  }

  #describe({ resellerId: _, commissionBasisPoints, payments, ...sale }) {
    const paidAmountMinor = paidBy(payments);
    const keptMinor = keptFrom(payments);
    const isCancelled = this.bookings().get(sale.bookingCode)?.status === 'cancelled';
    const commissionMinor = commissionFor(paidAmountMinor, commissionBasisPoints);
    return {
      ...sale,
      paidAmountMinor,
      refundedMinor: paidAmountMinor - keptMinor,
      commissionMinor,
      commissionPendingMinor: isCancelled
        ? 0
        : commissionFor(sale.amountMinor, commissionBasisPoints) - commissionMinor,
      commissionReversedMinor: commissionMinor - commissionFor(keptMinor, commissionBasisPoints),
      status: statusOf({ amountMinor: sale.amountMinor, paidAmountMinor, keptMinor }),
    };
  }
}
