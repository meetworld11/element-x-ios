//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Select UI test scenarios, launched with `UI_TESTS_SCREEN=select:<rawValue>`.
///
/// Shared with the `SelectUITests` runner. The required list lives in `Select/Tests/test-matrix.yml`.
enum SelectUITestsScenario: String, CaseIterable {
    /// A stored session is restored at launch and the home screen shows the Select session.
    case restoreSession
    /// A known number signs in by the WhatsApp code and lands on the home screen.
    case loginExisting
    /// The code errors: a number without WhatsApp, a wrong code, too many attempts, the resend countdown.
    case otpErrors
}
