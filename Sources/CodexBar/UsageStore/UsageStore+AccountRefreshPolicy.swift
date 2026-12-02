import CodexBarCore
import Foundation

extension UsageStore {
    static let tokenAccountMenuSnapshotLimit = 6

    func freshCodexVisibleAccountsForSnapshotHydration() -> [CodexVisibleAccount] {
        self.freshCodexVisibleAccountProjectionForAccountRefresh().visibleAccounts
    }

    /// Startup hydration must not show a cached snapshot that belongs to another email or workspace.
    static func cachedCodexSnapshotOwner(_ owner: CodexVisibleAccount, matches active: CodexVisibleAccount) -> Bool {
        guard let ownerEmail = CodexIdentityResolver.normalizeEmail(owner.email),
              ownerEmail == CodexIdentityResolver.normalizeEmail(active.email),
              let ownerWorkspace = CodexOpenAIWorkspaceResolver.normalizeWorkspaceAccountID(owner.workspaceAccountID)
        else { return false }
        return ownerWorkspace == CodexOpenAIWorkspaceResolver.normalizeWorkspaceAccountID(active.workspaceAccountID)
    }

    func tokenAccounts(for provider: UsageProvider) -> [ProviderTokenAccount] {
        guard TokenAccountSupportCatalog.support(for: provider) != nil else { return [] }
        return self.settings.tokenAccounts(for: provider)
    }

    func shouldFetchAllTokenAccounts(provider: UsageProvider, accounts: [ProviderTokenAccount]) -> Bool {
        guard TokenAccountSupportCatalog.support(for: provider) != nil else { return false }
        guard self.settings.effectiveSelectedTokenAccount(for: provider) != nil else { return false }
        if UserDefaults.standard.bool(forKey: "RefreshAllTokenAccountsInSegmentedLayout") {
            return accounts.count > 1
        }
        return self.settings.accountWidgetsEnabled && !accounts.isEmpty
            || self.settings.multiAccountMenuLayout == .stacked && accounts.count > 1
    }

    func shouldFetchAllCodexVisibleAccounts() -> Bool {
        // PAT is not a per-visible-account credential. Fan-out would fetch the same token for
        // every row and then reject its whoami identity against other accounts.
        guard !self.shouldUseAmbientCodexPATForUsage() else { return false }
        let projection = self.freshCodexVisibleAccountProjectionForAccountRefresh()
        if UserDefaults.standard.bool(forKey: "RefreshAllCodexAccountsInSegmentedLayout") {
            return projection.visibleAccounts.count > 1
        }
        return (self.settings.multiAccountMenuLayout == .stacked || self.settings.accountWidgetsEnabled)
            && projection.visibleAccounts.count > 1
    }
}
