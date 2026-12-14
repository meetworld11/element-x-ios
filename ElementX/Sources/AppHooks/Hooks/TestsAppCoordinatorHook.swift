//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

/// Lets a downstream build launch its own app coordinator for its UI and accessibility tests.
///
/// `Application` asks before choosing an upstream coordinator; the default keeps the upstream choice.
nonisolated protocol TestsAppCoordinatorProviding {
    /// The coordinator to launch, or `nil` to let `Application` pick the upstream one.
    @MainActor func makeTestsAppCoordinator(appDelegate: AppDelegate) -> AppCoordinatorProtocol?
}

extension TestsAppCoordinatorProviding {
    func makeTestsAppCoordinator(appDelegate: AppDelegate) -> AppCoordinatorProtocol? {
        nil
    }
}

nonisolated extension AppHooks: TestsAppCoordinatorProviding { }
