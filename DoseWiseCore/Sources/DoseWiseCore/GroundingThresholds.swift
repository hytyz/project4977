public struct GroundingThresholds: Sendable, Equatable {
  public let lowConfidence: Double
  public let approximateTokenShare: Double
  public let plausibleIntervalHours: ClosedRange<Int>
  public let plausibleDurationDays: ClosedRange<Int>

  public init(
    lowConfidence: Double,
    approximateTokenShare: Double,
    plausibleIntervalHours: ClosedRange<Int>,
    plausibleDurationDays: ClosedRange<Int>
  ) {
    self.lowConfidence = lowConfidence
    self.approximateTokenShare = approximateTokenShare
    self.plausibleIntervalHours = plausibleIntervalHours
    self.plausibleDurationDays = plausibleDurationDays
  }

  public static let standard = GroundingThresholds(
    lowConfidence: 0.5,
    approximateTokenShare: 0.6,
    plausibleIntervalHours: 1...48,
    plausibleDurationDays: 1...365
  )
}
