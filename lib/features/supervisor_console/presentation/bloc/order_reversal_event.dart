sealed class OrderReversalEvent {
  const OrderReversalEvent();
}

final class OrderReversalStarted extends OrderReversalEvent {
  const OrderReversalStarted();
}

final class OrderReversalCardReferenceEntered extends OrderReversalEvent {
  const OrderReversalCardReferenceEntered(this.reference);

  final String reference;
}

final class OrderReversalCardReferenceCancelled extends OrderReversalEvent {
  const OrderReversalCardReferenceCancelled();
}
