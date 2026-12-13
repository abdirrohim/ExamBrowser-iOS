import UIKit
import WebKit

class ViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {

    var webView: WKWebView!
    var blurView: UIVisualEffectView?

    let examURL = "https://www.cbtakm.smpntu1tanatidung.sch.id/"
    let customUserAgent = "CBT Khusus IOS v1"

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .white
        UIApplication.shared.isIdleTimerDisabled = true

        setupWebView()
        setupSecurityObservers()
        loadExamPage()
    }

    func setupWebView() {
        let contentController = WKUserContentController()

        let antiCopyJS = """
        var style = document.createElement('style');
        style.innerHTML = `
            * {
                -webkit-user-select: none !important;
                -webkit-touch-callout: none !important;
                user-select: none !important;
            }
            input, textarea {
                -webkit-user-select: text !important;
                user-select: text !important;
            }
        `;
        document.head.appendChild(style);

        document.addEventListener('copy', function(e) { e.preventDefault(); return false; });
        document.addEventListener('cut', function(e) { e.preventDefault(); return false; });
        document.addEventListener('paste', function(e) { e.preventDefault(); return false; });
        document.addEventListener('contextmenu', function(e) { e.preventDefault(); return false; });
        """

        let userScript = WKUserScript(source: antiCopyJS, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
        contentController.addUserScript(userScript)

        let config = WKWebViewConfiguration()
        config.userContentController = contentController
        config.websiteDataStore = WKWebsiteDataStore.nonPersistent()

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.customUserAgent = customUserAgent
        webView.allowsBackForwardNavigationGestures = false
        webView.scrollView.bounces = false

        view.addSubview(webView)
        webView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    func loadExamPage() {
        guard let url = URL(string: examURL) else { return }
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 30)
        webView.load(request)
    }

    func setupSecurityObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenCaptureChanged),
            name: UIScreen.capturedDidChangeNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenshotTaken),
            name: UIApplication.userDidTakeScreenshotNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillResignActive),
            name: UIApplication.willResignActiveNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(guidedAccessChanged),
            name: UIAccessibility.guidedAccessStatusDidChangeNotification,
            object: nil
        )
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        checkScreenRecording()
        checkGuidedAccessStatus()
    }

    @objc func screenCaptureChanged() {
        checkScreenRecording()
    }

    func checkScreenRecording() {
        if UIScreen.main.isCaptured {
            showSecurityOverlay(message: "PERINGATAN KEAMANAN!\nPerekaman layar / Screen Mirroring terdeteksi. Matikan terlebih dahulu untuk melanjutkan ujian.")
        } else {
            removeSecurityOverlay()
        }
    }

    @objc func screenshotTaken() {
        let alert = UIAlertController(
            title: "Pelanggaran Terdeteksi",
            message: "Dilarang mengambil tangkapan layar (Screenshot) selama ujian berlangsung!",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Mengerti", style: .destructive))
        present(alert, animated: true)
    }

    @objc func appWillResignActive() {
        if !UIAccessibility.isGuidedAccessEnabled {
            showSecurityOverlay(message: "ANDA KELUAR DARI HALAMAN UJIAN!\nAktifkan Guided Access atau lapor ke pengawas.")
        }
    }

    @objc func guidedAccessChanged() {
        checkGuidedAccessStatus()
    }

    func checkGuidedAccessStatus() {
        if !UIAccessibility.isGuidedAccessEnabled {
            let alert = UIAlertController(
                title: "Mode Kunci Belum Aktif",
                message: "Silakan aktifkan Guided Access (tekan tombol samping/home 3 kali) untuk mengunci layar selama ujian.",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "Saya Mengerti", style: .default))
            present(alert, animated: true)
        } else {
            removeSecurityOverlay()
        }
    }

    func showSecurityOverlay(message: String) {
        if blurView != nil { return }
        let blurEffect = UIBlurEffect(style: .dark)
        let blur = UIVisualEffectView(effect: blurEffect)
        blur.frame = view.bounds
        blur.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        let label = UILabel()
        label.text = message
        label.textColor = .white
        label.font = UIFont.boldSystemFont(ofSize: 18)
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false

        blur.contentView.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: blur.contentView.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: blur.contentView.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: blur.contentView.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(equalTo: blur.contentView.trailingAnchor, constant: -24)
        ])

        view.addSubview(blur)
        blurView = blur
    }

    func removeSecurityOverlay() {
        blurView?.removeFromSuperview()
        blurView = nil
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if navigationAction.targetFrame == nil {
            webView.load(navigationAction.request)
        }
        return nil
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .portrait
    }
}
