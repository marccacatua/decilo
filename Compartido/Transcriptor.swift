// Voz a texto dentro del iPhone, con Parakeet sobre el Neural Engine.
import Accelerate
import CoreML
import DeciloTexto
import FluidAudio
import Foundation

@MainActor
final class Transcriptor {
    /// Uno por proceso: iOS puede rehacer la vista del teclado y el modelo
    /// tiene que sobrevivir.
    static let compartido = Transcriptor()

    enum Falla: LocalizedError {
        case sinAcceso, sinModelo
        var errorDescription: String? {
            switch self {
            case .sinAcceso: "Activá el acceso total en Ajustes"
            case .sinModelo: "Abrí Decilo para descargar la voz"
            }
        }
    }

    private var motor: AsrManager?
    private var carga: Task<AsrManager, Error>?
    var listo: Bool { motor != nil }

    /// La primera carga después de instalar compila el modelo y tarda; las
    /// siguientes son rápidas.
    @discardableResult
    func cargar() async throws -> AsrManager {
        if let motor { return motor }
        if let carga { return try await carga.value }
        let tarea = Task { () throws -> AsrManager in
            guard let carpeta = Modelo.carpeta else { throw Falla.sinAcceso }
            guard Modelo.descargado else { throw Falla.sinModelo }
            do {
                return try await Self.armar(carpeta, .cpuAndNeuralEngine)
            } catch {
                registro.error("Falló el Neural Engine, sigo en CPU: \(error, privacy: .public)")
                return try await Self.armar(carpeta, .cpuOnly)
            }
        }
        carga = tarea
        defer { carga = nil }
        let nuevo = try await tarea.value
        motor = nuevo
        return nuevo
    }

    private static func armar(_ carpeta: URL, _ unidades: MLComputeUnits) async throws -> AsrManager {
        let config = MLModelConfiguration()
        config.computeUnits = unidades
        let modelos = try await AsrModels.load(from: carpeta, configuration: config, version: Modelo.version)
        let motor = AsrManager(config: ASRConfig(
            tdtConfig: TdtConfig(blankId: Modelo.version.blankId),
            encoderHiddenSize: Modelo.version.encoderHiddenSize))
        try await motor.loadModels(modelos)
        return motor
    }

    /// Devuelve el texto ya limpio, o vacío si no hubo voz.
    func transcribir(_ audio: [Float], frecuencia: Double) async throws -> String {
        guard Double(audio.count) >= frecuencia * 0.3, Self.hayVoz(audio, frecuencia) else { return "" }
        let motor = try await cargar()
        let muestras = try AudioConverter().resample(audio, from: frecuencia)
        var estado = TdtDecoderState.make(decoderLayers: await motor.decoderLayerCount)
        let r = try await motor.transcribe(muestras, decoderState: &estado, language: .spanish)
        return Limpiador.limpiar(r.text, opciones: Ajustes.opciones, vocabulario: Ajustes.palabras)
    }

    /// Con silencio puro el modelo inventa palabras. Umbral medido por
    /// parakeet-keyboard: silencio hasta 0,001; una palabra suave, 0,0019.
    private static func hayVoz(_ x: [Float], _ frecuencia: Double) -> Bool {
        let n = max(1, Int(frecuencia / 10))
        return stride(from: 0, to: x.count, by: n).contains { i in
            nivel(Array(x[i..<min(i + n, x.count)])) >= 0.0013
        }
    }

    static func nivel(_ x: [Float]) -> Float {
        guard !x.isEmpty else { return 0 }
        var rms: Float = 0
        vDSP_rmsqv(x, 1, &rms, vDSP_Length(x.count))
        return rms
    }

    /// De volumen a 0...1 para mover los rayos.
    static func visual(_ x: [Float]) -> Double {
        let db = 20 * log10(Double(max(nivel(x), 0.000_01)))
        return min(1, max(0, (db + 55) / 40))
    }
}
