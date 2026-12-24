/// Lifecycle status for `CheckoutSagaBloc` multi-leg execution (`#45`).
enum CheckoutSagaStatus {
  idle,
  loading,
  ready,
  executingLeg,
  holdingLeg,
  committingHolds,
  completed,
  failed,
}
