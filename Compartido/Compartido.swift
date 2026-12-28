// Lo que usan la app y el teclado: la carpeta compartida (App Group), el
// modelo de voz y los ajustes.
import DeciloTexto
import FluidAudio
import Foundation
import os

let registro = Logger(subsystem: "decilo", category: "dictado")

enum Grupo {
    /// Se define una sola vez, en project.yml.
    static let id = Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String ?? ""
    static var carpeta: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id)
    }
}

enum Modelo {
    /// Parakeet Ultra: español incluido, menos errores que v3. Si en algún
    /// iPhone no entrara en el teclado, .v3 es el reemplazo directo.
    static let version: AsrModelVersion = .ultra

    static var carpeta: URL? {
        Grupo.carpeta?
            .appendingPathComponent("Library/Application Support/Models", isDirectory: true)
            .appendingPathComponent(AsrModels.defaultCacheDirectory(for: version).lastPathComponent, isDirectory: true)
    }

    static var descargado: Bool {
        guard let carpeta else { return false }
        return AsrModels.modelsExist(at: carpeta, version: version)
    }
}

enum Ajustes {
    private static var datos: UserDefaults { UserDefaults(suiteName: Grupo.id) ?? .standard }

    static var opciones: Limpiador.Opciones {
        get { leer("opciones") ?? Limpiador.Opciones() }
        set { guardar(newValue, "opciones") }
    }
    static var palabras: [Palabra] {
        get { leer("palabras") ?? [] }
        set { guardar(newValue, "palabras") }
    }
    static var bienvenidaLista: Bool {
        get { datos.bool(forKey: "bienvenida") }
        set { datos.set(newValue, forKey: "bienvenida") }
    }

    private static func leer<T: Decodable>(_ clave: String) -> T? {
        datos.data(forKey: clave).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
    private static func guardar<T: Encodable>(_ valor: T, _ clave: String) {
        datos.set(try? JSONEncoder().encode(valor), forKey: clave)
    }
}
