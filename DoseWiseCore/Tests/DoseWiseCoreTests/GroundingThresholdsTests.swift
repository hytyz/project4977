import DoseWiseCore
import Testing

@Test func standardThresholdsMatchTheReport() {
  let standard = GroundingThresholds.standard
  #expect(standard.lowConfidence == 0.5)
  #expect(standard.approximateTokenShare == 0.6)
  #expect(standard.plausibleIntervalHours == 1...48)
  #expect(standard.plausibleDurationDays == 1...365)
}
