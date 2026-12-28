import Foundation

/// Una palabra propia: cómo se escribe y, si hace falta, cómo la escucha mal.
public struct Palabra: Codable, Hashable, Identifiable {
    public var id: UUID
    public var escrita: String
    public var seEscucha: [String]
    public init(_ escrita: String, seEscucha: [String] = [], id: UUID = UUID()) {
        self.id = id
        self.escrita = escrita
        self.seEscucha = seEscucha
    }
}

/// Corrige nombres y siglas comparando cómo suenan en español rioplatense:
/// b = v, s = c = z, ll = y, h muda, k = qu = c.
public enum Vocabulario {
    public static func aplicar(_ palabras: [Palabra], a texto: String) -> String {
        var t = texto
        // Las más largas primero, para que "Ana Paula" le gane a "Ana".
        for p in palabras.sorted(by: { $0.escrita.count > $1.escrita.count }) {
            let escrita = p.escrita.trimmingCharacters(in: .whitespaces)
            guard !escrita.isEmpty else { continue }
            for alias in p.seEscucha where !alias.trimmingCharacters(in: .whitespaces).isEmpty {
                let patron = NSRegularExpression.escapedPattern(for: alias.trimmingCharacters(in: .whitespaces))
                t = t.cambiar("(?i)(?<![\\p{L}\\p{N}])\(patron)(?![\\p{L}\\p{N}])") { _ in escrita }
            }
            t = porSonido(escrita, en: t)
        }
        return t
    }

    private static func porSonido(_ escrita: String, en texto: String) -> String {
        let clave = sonido(escrita)
        // Las cortas suenan como demasiadas palabras comunes.
        guard clave.count >= 4 else {
            let patron = NSRegularExpression.escapedPattern(for: escrita)
            return texto.cambiar("(?i)(?<![\\p{L}\\p{N}])\(patron)(?![\\p{L}\\p{N}])") { _ in escrita }
        }
        let re = try! NSRegularExpression(pattern: "[\\p{L}\\p{N}]+")
        let rangos = re.matches(in: texto, range: NSRange(texto.startIndex..., in: texto))
            .compactMap { Range($0.range, in: texto) }
        let largo = escrita.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).count
        var salida = "", desde = texto.startIndex, i = 0
        while i < rangos.count {
            var hubo = false
            // Una marca puede llegar partida ("whats app"): se prueba con una palabra más.
            for n in Set([largo, largo + 1]).sorted() where i + n <= rangos.count {
                let tramo = rangos[i].lowerBound..<rangos[i + n - 1].upperBound
                let pedazo = texto[tramo]
                guard !pedazo.contains(where: { ".,;:!?\n".contains($0) }), sonido(String(pedazo)) == clave else { continue }
                salida += texto[desde..<tramo.lowerBound] + escrita
                desde = tramo.upperBound
                i += n
                hubo = true
                break
            }
            if !hubo { i += 1 }
        }
        return salida + texto[desde...]
    }

    static func sonido(_ s: String) -> String {
        // La ñ se guarda antes de sacar tildes, para que "año" no sea "ano".
        var t = s.lowercased().replacingOccurrences(of: "ñ", with: "1")
            .folding(options: .diacriticInsensitive, locale: Locale(identifier: "es"))
        t = t.cambiar("[^a-z0-9]", "")
        for (de, a) in [("ch", "2"), ("ph", "f"), ("sh", "2"), ("qu", "k"), ("ck", "k"), ("ll", "y"),
                        ("c(?=[eiy])", "s"), ("c", "k"), ("gu(?=[ei])", "g"), ("g(?=[ei])", "j"),
                        ("h", ""), ("v", "b"), ("w", "gu"), ("z", "s"), ("x", "ks"), ("y$", "i")] {
            t = t.cambiar(de, a)
        }
        return t.cambiar("(.)\\1+", "$1")
    }
}
