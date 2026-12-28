import AVFAudio
import SwiftUI
import UIKit

/// Grabador de la app, que sí puede usar el micrófono directamente.
@MainActor
final class Grabador: ObservableObject {
    @Published var estado: Estado = .listo
    @Published var nivel: Double = 0
    @Published var texto = ""
    @Published var aviso: String?

    private let motor = AVAudioEngine()
    private var audio: [Float] = []
    private var frecuencia: Double = 48_000

    func tocar() {
        switch estado {
        case .listo: Task { await empezar() }
        case .escuchando: Task { await terminar() }
        default: break
        }
    }

    private func empezar() async {
        aviso = nil
        estado = .preparando
        do {
            try await Transcriptor.compartido.cargar()
            let sesion = AVAudioSession.sharedInstance()
            try sesion.setCategory(.record, mode: .measurement)
            try sesion.setActive(true)
            let formato = motor.inputNode.outputFormat(forBus: 0)
            guard formato.sampleRate > 0, formato.channelCount > 0 else { throw Transcriptor.Falla.sinAcceso }
            frecuencia = formato.sampleRate
            audio = []
            motor.inputNode.removeTap(onBus: 0)
            motor.inputNode.installTap(onBus: 0, bufferSize: 4096, format: formato) { [weak self] b, _ in
                guard let canal = b.floatChannelData?[0] else { return }
                let trozo = Array(UnsafeBufferPointer(start: canal, count: Int(b.frameLength)))
                Task { @MainActor in self?.sumar(trozo) }
            }
            try motor.start()
            estado = .escuchando
        } catch {
            estado = .listo
            aviso = (error as? Transcriptor.Falla)?.errorDescription ?? "No pude abrir el micrófono"
            registro.error("Grabador: \(error, privacy: .public)")
        }
    }

    private func sumar(_ trozo: [Float]) {
        guard estado == .escuchando else { return }
        audio.append(contentsOf: trozo)
        nivel = Transcriptor.visual(trozo)
    }

    private func terminar() async {
        motor.inputNode.removeTap(onBus: 0)
        motor.stop()
        estado = .escribiendo
        nivel = 0
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        do {
            let nuevo = try await Transcriptor.compartido.transcribir(audio, frecuencia: frecuencia)
            if nuevo.isEmpty { aviso = "No escuché nada. ¿Probamos de nuevo?" } else {
                texto += (texto.isEmpty ? "" : " ") + nuevo
            }
        } catch { aviso = "No pude escribirlo. Probá de nuevo." }
        audio = []
        estado = .listo
    }
}

struct InicioView: View {
    @StateObject private var grabador = Grabador()

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TextEditor(text: $grabador.texto)
                    .font(.title2.weight(.medium))
                    .scrollContentBackground(.hidden)
                    .padding(14)
                    .background(Color.nube, in: RoundedRectangle(cornerRadius: 26))
                    .overlay(alignment: .topLeading) {
                        if grabador.texto.isEmpty {
                            Text("Lo que digas aparece acá.")
                                .font(.title2.weight(.medium)).foregroundStyle(Color.suave)
                                .padding(.horizontal, 19).padding(.vertical, 22).allowsHitTesting(false)
                        }
                    }
                if !grabador.texto.isEmpty {
                    HStack {
                        Button("Copiar", systemImage: "doc.on.doc") { UIPasteboard.general.string = grabador.texto }
                        Spacer()
                        ShareLink(item: grabador.texto) { Label("Compartir", systemImage: "square.and.arrow.up") }
                        Spacer()
                        Button("Borrar", systemImage: "trash") { grabador.texto = "" }
                    }
                    .font(.subheadline.weight(.bold)).frame(minHeight: 44).padding(.horizontal, 8)
                }
                Text(leyenda).font(.headline).foregroundStyle(Color.suave)
                BotonSol(estado: grabador.estado, nivel: grabador.nivel, tamano: 200) { grabador.tocar() }
            }
            .padding(20)
            .foregroundStyle(Color.texto)
            .background(Color.cielo.ignoresSafeArea())
            .navigationTitle("Decilo")
            .toolbar {
                NavigationLink { PalabrasView() } label: { Image(systemName: "character.book.closed.fill") }
                    .accessibilityLabel("Tus palabras")
                NavigationLink { AjustesView() } label: { Image(systemName: "gearshape.fill") }
                    .accessibilityLabel("Ajustes")
            }
        }
    }

    private var leyenda: String {
        if let aviso = grabador.aviso { return aviso }
        switch grabador.estado {
        case .listo: return "Tocá el sol y decilo"
        case .preparando: return "Preparando la voz…"
        case .escuchando: return "Te escucho"
        case .escribiendo: return "Escribiendo…"
        }
    }
}
