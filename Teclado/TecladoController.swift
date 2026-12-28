import SwiftUI
import UIKit

final class TecladoController: UIInputViewController {
    private let teclas = Teclas()

    override func viewDidLoad() {
        super.viewDidLoad()
        teclas.controlador = self
        let hoja = UIHostingController(rootView: TecladoView(dictado: .compartido, teclas: teclas))
        hoja.view.backgroundColor = .clear
        hoja.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(hoja)
        view.addSubview(hoja.view)
        let alto = view.heightAnchor.constraint(equalToConstant: 286)
        alto.priority = UILayoutPriority(999)
        NSLayoutConstraint.activate([
            alto,
            hoja.view.topAnchor.constraint(equalTo: view.topAnchor),
            hoja.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            hoja.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hoja.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        hoja.didMove(toParent: self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Dictado.compartido.alTerminar = { [weak self] in self?.teclas.dictar($0) }
        teclas.actualizar()
        if hasFullAccess { Dictado.compartido.preparar(en: view) }
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        teclas.muestraGlobo = needsInputModeSwitchKey
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        teclas.actualizar()
    }
}

/// Todo lo que el teclado escribe en la otra app.
@MainActor
final class Teclas: ObservableObject {
    weak var controlador: UIInputViewController?
    @Published var muestraGlobo = false
    @Published var mayuscula = false
    @Published var accesoTotal = false
    @Published private(set) var ultimo: String?

    private var proxy: UITextDocumentProxy? { controlador?.textDocumentProxy }

    func actualizar() {
        let acceso = controlador?.hasFullAccess ?? false
        if accesoTotal != acceso { accesoTotal = acceso }
        let antes = proxy?.documentContextBeforeInput ?? ""
        let recortado = antes.trimmingCharacters(in: .whitespaces)
        mayuscula = recortado.isEmpty || (antes != recortado && ".!?".contains(recortado.last!)) || antes.hasSuffix("\n")
        // Deshacer solo vale mientras el dictado siga pegado al cursor.
        if let ultimo, !antes.isEmpty, !ultimo.hasSuffix(antes), !antes.hasSuffix(ultimo) { self.ultimo = nil }
    }

    func escribir(_ s: String) {
        ultimo = nil
        proxy?.insertText(s)
    }

    func borrar() {
        ultimo = nil
        proxy?.deleteBackward()
    }

    func dictar(_ texto: String) {
        let previo = proxy?.documentContextBeforeInput?.last
        let pegado = previo.map { !$0.isWhitespace && !"¿¡(\"“".contains($0) } ?? false
        let completo = (pegado ? " " : "") + texto
        proxy?.insertText(completo)
        ultimo = completo
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    func deshacer() {
        guard let ultimo else { return }
        for _ in ultimo { proxy?.deleteBackward() }
        self.ultimo = nil
    }

    func otroTeclado() { controlador?.advanceToNextInputMode() }
}
