import AVFAudio
import FluidAudio
import SwiftUI

@main
struct DeciloApp: App {
    @StateObject private var preparacion = Preparacion()
    @State private var lista = Ajustes.bienvenidaLista

    var body: some Scene {
        WindowGroup {
            Group {
                if lista {
                    InicioView()
                } else {
                    BienvenidaView { Ajustes.bienvenidaLista = true; lista = true }
                }
            }
            .environmentObject(preparacion)
            .fontDesign(.rounded)
            .tint(Color.texto)
        }
    }
}

@MainActor
final class Preparacion: ObservableObject {
    enum Voz: Equatable { case falta, bajando(Double), lista, fallo(String) }

    @Published var microfono = AVAudioApplication.shared.recordPermission
    @Published var voz: Voz = Modelo.descargado ? .lista : .falta

    func pedirMicrofono() async {
        _ = await AVAudioApplication.requestRecordPermission()
        microfono = AVAudioApplication.shared.recordPermission
    }

    func actualizar() { microfono = AVAudioApplication.shared.recordPermission }

    func descargar() async {
        if case .bajando = voz { return }
        guard let carpeta = Modelo.carpeta else { voz = .fallo("Falta configurar el App Group"); return }
        voz = .bajando(0)
        do {
            try FileManager.default.createDirectory(at: carpeta.deletingLastPathComponent(), withIntermediateDirectories: true)
            _ = try await AsrModels.download(to: carpeta, version: Modelo.version) { [weak self] p in
                let fraccion = p.fractionCompleted
                Task { @MainActor in
                    guard let self, case .bajando = self.voz else { return }
                    self.voz = .bajando(fraccion)
                }
            }
            voz = Modelo.descargado ? .lista : .fallo("La descarga quedó incompleta")
        } catch {
            voz = .fallo("Se cortó la descarga. Revisá la conexión.")
            registro.error("Descarga: \(error, privacy: .public)")
        }
    }
}
