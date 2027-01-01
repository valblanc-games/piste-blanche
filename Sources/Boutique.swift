import StoreKit
import UIKit

// Pack Premium : un seul achat, payé une fois, géré et vérifié par l'App Store (StoreKit 2).
@MainActor
final class Boutique {
    static let produitID = "pb.premium"
    private static let cle = "premium"

    private var produit: Product?
    private var suivi: Task<Void, Never>?
    private(set) var possede = UserDefaults.standard.bool(forKey: Boutique.cle)
    var change: (() -> Void)?
    var prix: String? { produit?.displayPrice }

    func demarrer() {
        // achats validés plus tard (accord d'un parent), faits sur un autre appareil ou remboursés
        suivi = Task { [weak self] in
            for await r in StoreKit.Transaction.updates {
                if case .verified(let t) = r { await t.finish() }
                await self?.verifier()
            }
        }
        Task {
            await charger()
            await verifier()
        }
    }

    private func charger() async {
        produit = try? await Product.products(for: [Boutique.produitID]).first
        change?()
    }

    // Seul l'App Store dit si l'achat est valable. La réponse est gardée pour pouvoir jouer sans internet.
    private func verifier() async {
        var ok = false
        for await r in StoreKit.Transaction.currentEntitlements {
            if case .verified(let t) = r, t.productID == Boutique.produitID, t.revocationDate == nil { ok = true }
        }
        possede = ok
        UserDefaults.standard.set(ok, forKey: Boutique.cle)
        change?()
    }

    // ok : acheté ; wait : un parent doit accepter ; no : annulé ; err : App Store injoignable
    func acheter(dans scene: UIScene?) async -> String {
        if produit == nil { await charger() }
        guard let produit else { return "err" }
        do {
            let resultat: Product.PurchaseResult
            if #available(iOS 17.0, *), let scene {
                resultat = try await produit.purchase(confirmIn: scene)
            } else {
                resultat = try await produit.purchase()
            }
            switch resultat {
            case .success(let r):
                guard case .verified(let t) = r else { return "err" }
                await t.finish()
                await verifier()
                return possede ? "ok" : "err"
            case .pending:
                return "wait"
            case .userCancelled:
                return "no"
            @unknown default:
                return "err"
            }
        } catch {
            return "err"
        }
    }

    func restaurer() async -> String {
        do { try await AppStore.sync() } catch { return "no" }
        await verifier()
        return possede ? "ok" : "none"
    }
}
