import Foundation

extension VaultStore {
    static func previewLocked() -> VaultStore {
        VaultStore(vaultClient: .mock(state: .locked))
    }

    static func previewUnlockedEmpty() -> VaultStore {
        previewUnlocked(state: .unlockedEmpty)
    }

    static func previewUnlockedSeeded() -> VaultStore {
        previewUnlocked(state: .unlockedSeeded)
    }

    private static func previewUnlocked(state: VaultClient.MockState) -> VaultStore {
        let store = VaultStore(vaultClient: .mock(state: state))
        store.selectVaultURL(URL(fileURLWithPath: "/tmp/naivault-preview.naivl"))
        store.unlockVault()
        return store
    }
}
