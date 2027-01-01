import GameKit
import UIKit
import WebKit

// Pont entre le jeu et l'iPhone : vibrations, classements Game Center, achat, copie de la sauvegarde.
// Le jeu n'envoie que des messages courts ; tout ce qui arrive est vérifié avant d'être utilisé.
@MainActor
final class Pont: NSObject, WKScriptMessageHandler {
    weak var web: WKWebView?
    weak var ecran: UIViewController?

    private let boutique = Boutique()
    private let secousses = [UIImpactFeedbackGenerator(style: .light),
                             UIImpactFeedbackGenerator(style: .medium),
                             UIImpactFeedbackGenerator(style: .heavy)]
    private var enAttente: [String: Int] = [:]
    private var connexion: UIViewController?
    private var demarre = false

    private static let cleSauvegarde = "sauvegarde"
    // nom dans le jeu : identifiant dans App Store Connect, plus haute valeur possible
    private static let classements: [String: (id: String, max: Int)] = [
        "etoiles": ("pb.etoiles", 400),
        "avalanche": ("pb.avalanche", 99),
        "saut": ("pb.saut", 500)
    ]

    // Écrit dans la page avant le jeu : le jeu sait tout de suite s'il y a une sauvegarde et un achat.
    func scriptDeDepart() -> String {
        let sauvegarde = Pont.js(UserDefaults.standard.string(forKey: Pont.cleSauvegarde))
        return """
        window.PBA=(()=>{const P=o=>{try{webkit.messageHandlers.pb.postMessage(o)}catch(e){}};let K=\(sauvegarde),fin=null;
        const A={buzz:k=>P({f:'buzz',k}),score:(k,v)=>P({f:'score',k,v}),board:()=>P({f:'board'}),priv:()=>P({f:'priv'}),
        keep:v=>{K=v;P({f:'keep',v})},kept:()=>K,iap:{price:null,own:\(boutique.possede)},
        buy:f=>{fin=f;P({f:'buy'})},restore:f=>{fin=f;P({f:'restore'})},
        end:s=>{const f=fin;fin=null;if(f)f(s)},state:(p,o)=>{A.iap.price=p;A.iap.own=o;if(A.changed)A.changed()}};return A})();
        """
    }

    func demarrer() {
        guard !demarre else { return }
        demarre = true
        boutique.change = { [weak self] in self?.envoyerEtat() }
        boutique.demarrer()
        GKLocalPlayer.local.authenticateHandler = { ecranConnexion, _ in
            Task { @MainActor [weak self] in
                // On garde l'écran de connexion : il ne s'ouvre que si le joueur touche « Classements ».
                self?.connexion = ecranConnexion
                self?.envoyerScores()
            }
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let m = message.body as? [String: Any], let f = m["f"] as? String else { return }
        switch f {
        case "buzz":
            let k = min(3, max(1, (m["k"] as? NSNumber)?.intValue ?? 1)) - 1
            secousses[k].impactOccurred()
            secousses[k].prepare()
        case "score":
            guard let nom = m["k"] as? String, let c = Pont.classements[nom], let v = (m["v"] as? NSNumber)?.intValue,
                  v > 0, v <= c.max else { return }
            enAttente[c.id] = max(v, enAttente[c.id] ?? 0)
            envoyerScores()
        case "board":
            ouvrirClassements()
        case "priv":
            let n = UINavigationController(rootViewController: PageController())
            ecran?.present(n, animated: true)
        case "keep":
            // le jeu signe sa sauvegarde ; l'appli en garde seulement une copie
            guard let v = m["v"] as? String, v.hasPrefix("2."), v.count < 300_000 else { return }
            UserDefaults.standard.set(v, forKey: Pont.cleSauvegarde)
        case "buy":
            Task { let r = await boutique.acheter(dans: ecran?.view.window?.windowScene); terminer(r) }
        case "restore":
            Task { let r = await boutique.restaurer(); terminer(r) }
        default:
            break
        }
    }

    // MARK: achat

    private func terminer(_ resultat: String) {
        envoyerEtat()
        lancer("PBA.end(\(Pont.js(resultat)))")
    }

    private func envoyerEtat() {
        lancer("PBA.state(\(Pont.js(boutique.prix)),\(boutique.possede))")
    }

    private func lancer(_ script: String) {
        web?.evaluateJavaScript("try{\(script)}catch(e){}", completionHandler: nil)
    }

    private static func js(_ texte: String?) -> String {
        guard let texte, let d = try? JSONEncoder().encode(texte), let s = String(data: d, encoding: .utf8) else { return "null" }
        return s
    }

    // MARK: Game Center

    private func envoyerScores() {
        guard GKLocalPlayer.local.isAuthenticated, !enAttente.isEmpty else { return }
        let lot = enAttente
        enAttente = [:]
        for (id, valeur) in lot {
            GKLeaderboard.submitScore(valeur, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [id]) { _ in }
        }
    }

    private func ouvrirClassements() {
        if GKLocalPlayer.local.isAuthenticated {
            GKAccessPoint.shared.parentWindow = ecran?.view.window
            GKAccessPoint.shared.trigger(state: .leaderboards) {}
        } else if let c = connexion {
            ecran?.present(c, animated: true)
        } else {
            let francais = Locale.preferredLanguages.first?.hasPrefix("fr") ?? false
            let a = UIAlertController(
                title: "Game Center",
                message: francais ? "Connecte-toi à Game Center dans les Réglages de l’iPhone pour voir les classements."
                                  : "Sign in to Game Center in your iPhone Settings to see the leaderboards.",
                preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "OK", style: .default))
            ecran?.present(a, animated: true)
        }
    }
}
