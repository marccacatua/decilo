// Un dictado en el teclado: grabar, transcribir y entregar el texto.
import SwiftUI
import UIKit

@MainActor
final class Dictado: ObservableObject {
    static let compartido = Dictado()

    /// Limita la memoria y cuánto puede quedar abierto el micrófono.
    static let maximo: Double = 180

    @Published private(set) var estado: Estado = .listo
    @Published private(set) var nivel: Double = 0
    @Published private(set) var inicio: Date?
    @Published var aviso: String?

    var alTerminar: ((String) -> Void)?

    private weak var vista: UIView?
    private var micro: WebMicCapture?
    private var audio: [Float] = []
    private var frecuencia: Double = 48_000
    private var hayAudio = false
    private var frenando = false
    private var intento = 1
    private var reconstrucciones = 0
    private var guardia: Task<Void, Never>?

    /// Al aparecer el teclado: carga el modelo y prepara el micrófono, sin abrirlo.
    func preparar(en vista: UIView) {
        self.vista = vista
        guard estado == .listo else { return }
        // Una vista web que quedó en un teclado viejo se cuelga.
        if micro?.isHosted(in: vista) != true { rehacerMicro() }
        Task {
            do { try await Transcriptor.compartido.cargar() } catch { aviso = error.localizedDescription }
        }
    }

    func tocar() {
        switch estado {
        case .listo: empezar()
        case .escuchando: terminar()
        case .preparando, .escribiendo: break
        }
    }

    private func empezar() {
        aviso = nil
        estado = .preparando
        Task {
            do {
                try await Transcriptor.compartido.cargar()
            } catch {
                estado = .listo
                aviso = error.localizedDescription
                return
            }
            guard let vista else { estado = .listo; return }
            if micro?.isHosted(in: vista) != true { rehacerMicro() }
            audio.removeAll(keepingCapacity: true)
            hayAudio = false
            frenando = false
            intento = 1
            micro?.start()
            vigilar()
        }
    }

    private func terminar() {
        guard estado == .escuchando, !frenando else { return }
        frenando = true
        micro?.stop()
        guardia?.cancel()
        // Si la página no confirma, se transcribe lo que llegó.
        guardia = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            self?.transcribir()
        }
    }

    /// Sin audio en 2,5 s: un intento más con una página nueva.
    private func vigilar() {
        guardia?.cancel()
        guardia = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(2500))
            guard let self, !Task.isCancelled, self.estado == .preparando, !self.hayAudio else { return }
            self.reintentar()
        }
    }

    private func reintentar() {
        guard intento == 1 else {
            micro?.stop()
            volver("No pude abrir el micrófono. Tocá para probar de nuevo.")
            return
        }
        intento = 2
        rehacerMicro()
        micro?.start()
        vigilar()
    }

    private func rehacerMicro() {
        guard let vista else { return }
        micro?.tearDown()
        let nuevo = WebMicCapture(host: vista)
        nuevo.onEvent = { [weak self] in self?.recibir($0) }
        micro = nuevo
    }

    private func recibir(_ evento: WebMicCapture.Event) {
        switch evento {
        case .started(let hz, _):
            guard estado == .preparando else { return }
            if hz > 0 { frecuencia = hz } else { reintentar() }
        case .samples(let trozo):
            guard estado == .preparando || estado == .escuchando else { return }
            if !hayAudio {
                // Ceros exactos son un micrófono muerto, no silencio.
                guard trozo.contains(where: { $0 != 0 }) else { return }
                hayAudio = true
                guardia?.cancel()
                inicio = Date()
                estado = .escuchando
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
            audio.append(contentsOf: trozo)
            nivel = Transcriptor.visual(trozo)
            if Double(audio.count) >= Self.maximo * frecuencia { terminar() }
        case .stopped:
            transcribir()
        case .interrupted:
            // La página manda "stopped" después, con lo grabado hasta ahí.
            if estado == .preparando { reintentar() }
        case .failed(let mensaje):
            registro.error("Micrófono: \(mensaje, privacy: .public)")
            guard estado == .preparando || estado == .escuchando else { return }
            volver(mensaje.contains("NotAllowed") ? "Abrí Decilo y permití el micrófono" : "No pude abrir el micrófono")
        case .processTerminated:
            micro?.tearDown()
            micro = nil
            if estado == .escuchando { transcribir() } else if estado == .preparando { volver("Tocá para probar de nuevo") }
        case .healthy:
            reconstrucciones = 0
        case .unhealthy:
            guard estado == .listo, reconstrucciones < 3 else { return }
            reconstrucciones += 1
            rehacerMicro()
        case .info:
            break
        }
    }

    private func transcribir() {
        guard estado == .escuchando else { return }
        guardia?.cancel()
        estado = .escribiendo
        nivel = 0
        inicio = nil
        let grabado = audio
        audio = []
        Task {
            do {
                let texto = try await Transcriptor.compartido.transcribir(grabado, frecuencia: frecuencia)
                estado = .listo
                if texto.isEmpty { aviso = "No escuché nada. ¿Probamos de nuevo?" } else { alTerminar?(texto) }
            } catch {
                volver("No pude escribirlo. Probá de nuevo.")
                registro.error("Transcripción: \(error, privacy: .public)")
            }
        }
    }

    private func volver(_ mensaje: String) {
        guardia?.cancel()
        audio = []
        nivel = 0
        inicio = nil
        estado = .listo
        aviso = mensaje
    }
}
