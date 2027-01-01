import UIKit
import WebKit

// Le jeu : une vue web en plein écran qui ne lit que les fichiers rangés dans l'appli.
final class JeuController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private let fond = UIColor(red: 0.133, green: 0.078, blue: 0.243, alpha: 1)
    private let pont = Pont()
    private var web: WKWebView?

    override var prefersStatusBarHidden: Bool { true }
    // Les pédales sont en bas de l'écran : il faut glisser deux fois pour quitter le jeu.
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = fond

        let c = WKWebViewConfiguration()
        c.setURLSchemeHandler(Fichiers(), forURLScheme: Fichiers.schema)
        c.mediaTypesRequiringUserActionForPlayback = []
        c.allowsInlineMediaPlayback = true
        c.userContentController.addUserScript(
            WKUserScript(source: pont.scriptDeDepart(), injectionTime: .atDocumentStart, forMainFrameOnly: true))
        c.userContentController.add(pont, name: "pb")

        let w = WKWebView(frame: view.bounds, configuration: c)
        w.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        w.isOpaque = false
        w.backgroundColor = fond
        w.scrollView.backgroundColor = fond
        w.scrollView.isScrollEnabled = false
        w.scrollView.bounces = false
        w.scrollView.contentInsetAdjustmentBehavior = .never
        w.allowsLinkPreview = false
        w.allowsBackForwardNavigationGestures = false
        w.navigationDelegate = self
        w.uiDelegate = self
        view.addSubview(w)
        web = w

        pont.web = w
        pont.ecran = self
        if let u = Fichiers.adresse("index.html") { w.load(URLRequest(url: u)) }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
        pont.demarrer()
    }

    // Rien ne sort de l'appli : seules ses propres pages peuvent s'ouvrir.
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        return navigationAction.request.url?.scheme == Fichiers.schema ? .allow : .cancel
    }

    // Fond opaque une fois la page là : moins de travail pour l'écran pendant le jeu.
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { webView.isOpaque = true }

    // Si iOS ferme la page pour récupérer de la mémoire, on la relance ; la partie est déjà sauvegardée.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }

    // Direction par inclinaison : le joueur vient de la choisir dans le menu, pas besoin d'une deuxième question.
    func webView(_ webView: WKWebView, requestDeviceOrientationAndMotionPermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo,
                 decisionHandler: @escaping @MainActor @Sendable (WKPermissionDecision) -> Void) {
        decisionHandler(.grant)
    }
}

// Sert les fichiers du dossier « www » à la vue web, et rien d'autre.
final class Fichiers: NSObject, WKURLSchemeHandler {
    static let schema = "piste"
    private static let permis: Set<String> = ["index.html", "confidentialite.html"]

    static func adresse(_ nom: String) -> URL? { URL(string: "\(schema)://localhost/\(nom)") }

    func webView(_ webView: WKWebView, start urlSchemeTask: any WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url,
              Fichiers.permis.contains(url.lastPathComponent),
              let fichier = Bundle.main.url(forResource: url.lastPathComponent, withExtension: nil, subdirectory: "www"),
              let contenu = try? Data(contentsOf: fichier),
              let reponse = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: [
                  "Content-Type": "text/html; charset=utf-8",
                  "Content-Length": String(contenu.count),
                  "Cache-Control": "no-store"
              ]) else {
            urlSchemeTask.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        urlSchemeTask.didReceive(reponse)
        urlSchemeTask.didReceive(contenu)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: any WKURLSchemeTask) {}
}

// Page « Confidentialité », lue dans l'appli, sans JavaScript.
final class PageController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let c = WKWebViewConfiguration()
        c.setURLSchemeHandler(Fichiers(), forURLScheme: Fichiers.schema)
        c.defaultWebpagePreferences.allowsContentJavaScript = false
        let w = WKWebView(frame: view.bounds, configuration: c)
        w.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(w)
        if let u = Fichiers.adresse("confidentialite.html") { w.load(URLRequest(url: u)) }
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
    }
}
