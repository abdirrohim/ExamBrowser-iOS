import UIKit
import WebKit

class ViewController: UIViewController, WKNavigationDelegate {

    // GANTI DENGAN URL APLIKASI WEB / CBT ANDA
    private let targetURL = "https://www.cbtakm.smpntu1tanatidung.sch.id/"

    private var webView: WKWebView!
    private let secureField = UITextField()
    private let lockWarningView = UIView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        setupSecureWebView()
        setupGuidedAccessOverlay()
        observeSecurityStates()

        updateLockStatus()
    }

    private func setupSecureWebView() {
        let antiCopyJS = """
        var style = document.createElement('style');
        style.innerHTML = '* { -webkit-user-select: none !important; -webkit-touch-callout: none !important; user-select: none !important; } input, textarea { -webkit-user-select: auto !important; user-select: auto !important; }';
        document.head.appendChild(style);
        document.addEventListener('copy', function(e) { e.preventDefault(); });
        document.addEventListener('cut', function(e) { e.preventDefault(); });
        document.addEventListener('paste', function(e) { e.preventDefault(); });
        document.addEventListener('contextmenu', function(e) { e.preventDefault(); });
        """

        let userScript = WKUserScript(source: antiCopyJS, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
        let contentController = WKUserContentController()
        contentController.addUserScript(userScript)

        let config = WKWebViewConfiguration()
        config.userContentController = contentController

        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = false
        webView.translatesAutoresizingMaskIntoConstraints = false

        secureField.isSecureTextEntry = true
        secureField.isUserInteractionEnabled = true
        secureField.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(secureField)

        NSLayoutConstraint.activate([
            secureField.topAnchor.constraint(equalTo: view.topAnchor),
            secureField.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            secureField.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            secureField.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        if let secureContainer = secureField.subviews.first {
            secureContainer.isUserInteractionEnabled = true
            secureContainer.addSubview(webView)
            NSLayoutConstraint.activate([
                webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
                webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
            ])
        } else {
            view.addSubview(webView)
            NSLayoutConstraint.activate([
                webView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
                webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                webView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
            ])
        }
    }

    private func setupGuidedAccessOverlay() {
        lockWarningView.backgroundColor = .systemBackground
        lockWarningView.translatesAutoresizingMaskIntoConstraints = false

        let label = UILabel()
        label.numberOfLines = 0
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 17, weight: .medium)
        label.text = """
        Mode Kunci Layar Belum Aktif

        Aktifkan Guided Access terlebih dahulu:
        1. Buka Pengaturan > Aksesibilitas > Akses Terpandu (Guided Access) dan nyalakan.
        2. Kembali ke aplikasi ini, lalu tekan tombol Samping / Home 3 kali.
        3. Ketuk 'Mulai' di pojok kanan atas.
        """
        label.translatesAutoresizingMaskIntoConstraints = false

        lockWarningView.addSubview(label)
        view.addSubview(lockWarningView)

        NSLayoutConstraint.activate([
            lockWarningView.topAnchor.constraint(equalTo: view.topAnchor),
            lockWarningView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            lockWarningView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            lockWarningView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            label.centerYAnchor.constraint(equalTo: lockWarningView.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: lockWarningView.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(equalTo: lockWarningView.trailingAnchor, constant: -24)
        ])
    }

    private func observeSecurityStates() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateLockStatus),
            name: UIAccessibility.guidedAccessStatusDidChangeNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenCaptureChanged),
            name: UIScreen.capturedDidChangeNotification,
            object: nil
        )
    }

    @objc private func updateLockStatus() {
        DispatchQueue.main.async {
            let isLocked = UIAccessibility.isGuidedAccessEnabled
            self.lockWarningView.isHidden = isLocked

            if isLocked {
                if self.webView.url == nil, let url = URL(string: self.targetURL) {
                    self.webView.load(URLRequest(url: url))
                }
            } else {
                self.webView.loadHTMLString("", baseURL: nil)
            }
        }
    }

    @objc private func screenCaptureChanged() {
        webView.isHidden = UIScreen.main.isCaptured
    }

    override var prefersStatusBarHidden: Bool {
        return true
    }
}
