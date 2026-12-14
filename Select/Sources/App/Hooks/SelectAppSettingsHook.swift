//
// Copyright 2026 Select
//
// SPDX-License-Identifier: AGPL-3.0-only
//

import Foundation

/// Points the app at the closed Select server: one account provider, our push gateway, knocking on.
///
/// The backend base URL is not configured here; `SelectServiceDiscovery` finds it in `.well-known` (P3.2).
struct SelectAppSettingsHook: AppSettingsHookProtocol {
    /// The Matrix server name, from the `SELECT_SERVER_NAME` build setting (`select.test` in debug).
    let serverName: String
    
    func configure(_ appSettings: AppSettings) -> AppSettings {
        appSettings.override(accountProviders: [.managed(serverName: serverName, baseURL: url(host: "matrix.\(serverName)"))],
                             allowOtherAccountProviders: false,
                             hideBrandChrome: appSettings.hideBrandChrome,
                             pushGatewayBaseURL: url(host: "push.\(serverName)"),
                             oAuthRedirectURL: appSettings.oAuthRedirectURL,
                             oAuthClientURIPath: appSettings.oAuthClientURIPath,
                             websiteURL: appSettings.websiteURL,
                             logoURL: appSettings.logoURL,
                             copyrightURL: appSettings.copyrightURL,
                             acceptableUseURL: appSettings.acceptableUseURL,
                             privacyURL: appSettings.privacyURL,
                             encryptionURL: appSettings.encryptionURL,
                             deviceVerificationURL: appSettings.deviceVerificationURL,
                             chatBackupDetailsURL: appSettings.chatBackupDetailsURL,
                             identityPinningViolationDetailsURL: appSettings.identityPinningViolationDetailsURL,
                             historySharingDetailsURL: appSettings.historySharingDetailsURL,
                             elementWebHosts: appSettings.elementWebHosts,
                             accountProvisioningHost: appSettings.accountProvisioningHost,
                             bugReportApplicationID: appSettings.bugReportApplicationID,
                             analyticsTermsURL: appSettings.analyticsTermsURL,
                             bundledMapTilerConfiguration: appSettings.bundledMapTilerConfiguration)
        appSettings.knockingEnabled = true
        return appSettings
    }
    
    private func url(host: String) -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        guard let url = components.url else {
            fatalError("Invalid Select server name \(serverName)")
        }
        return url
    }
}

extension InfoPlistReader {
    /// The Matrix server name baked into the app by the `SELECT_SERVER_NAME` build setting.
    var selectServerName: String {
        guard let serverName = Bundle.main.object(forInfoDictionaryKey: "SelectServerName") as? String, !serverName.isEmpty else {
            fatalError("SelectServerName is missing from Info.plist: generate the project with Select/Tools/bootstrap.sh")
        }
        return serverName
    }
}
