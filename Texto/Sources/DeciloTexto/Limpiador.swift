import Foundation

/// Limpieza por reglas del texto dictado en español. Es conservadora a
/// propósito: ante la duda deja lo que la persona dijo.
public struct Limpiador {
    public struct Opciones: Equatable, Codable {
        public var muletillas = true
        public var repeticiones = true
        /// "el martes, no, perdón, el miércoles" → "el miércoles"
        public var correcciones = true
        /// "punto y aparte", "nueva línea"
        public var comandos = true
        public init() {}
    }

    public static func limpiar(_ crudo: String, opciones: Opciones = Opciones(),
                               vocabulario: [Palabra] = []) -> String {
        var t = crudo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return "" }
        if opciones.muletillas { t = sacarMuletillas(t) }
        if opciones.repeticiones { t = sacarRepeticiones(t) }
        if opciones.correcciones { t = aplicarCorrecciones(t) }
        if opciones.comandos { t = aplicarComandos(t) }
        t = ordenarEspacios(t)
        t = abrirSignos(t)
        t = mayusculas(t)
        return Vocabulario.aplicar(vocabulario, a: t)
    }

    // MARK: Muletillas

    static func sacarMuletillas(_ texto: String) -> String {
        var t = texto
        // Sonidos: "eh", "ehh", "em", "mmm". "¿eh?" y "¡eh!" significan algo.
        t = t.cambiar("(?i)(?<![¿¡\\p{L}])(?:e+h+|e+m+|m{2,}|a+hm+)(?!\\p{L})(?!\\s*[?!])[,.…]*\\s*", "")
        // "esteee" nunca es el demostrativo.
        t = t.cambiar("(?i)(?<!\\p{L})est(?:e{2,})(?!\\p{L})[,.…]*\\s*", "")
        // "este", "o sea" y "digamos" solo si van aislados entre pausas:
        // "este informe" y "o sea que no viene" quedan como están.
        t = t.cambiar("(?i)(^|[.!?…]\\s+|,\\s*)(?:este|o sea|digamos)\\s*(?:,|…|\\.{3})\\s*") { g in
            let antes = g[1]
            return antes.hasPrefix(",") ? ", " : antes
        }
        return t
    }

    // MARK: Repeticiones

    /// Solo palabras que nadie repite a propósito. "no, no", "muy muy" o
    /// "sí, sí" son énfasis y quedan.
    private static let repetibles =
        "el|la|los|las|un|una|de|del|que|en|y|a|al|por|para|con|se|me|te|lo|le|mi|tu|su|es|como|cuando|pero|porque|yo"

    static func sacarRepeticiones(_ texto: String) -> String {
        texto.cambiar("(?i)(?<!\\p{L})(\(repetibles))(?:,?\\s+\\1)+(?!\\p{L})") { $0[1] }
    }

    // MARK: Correcciones sobre la marcha

    private static let dias = "lunes|martes|miércoles|miercoles|jueves|viernes|sábado|sabado|domingo"
    private static let meses =
        "enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|setiembre|octubre|noviembre|diciembre"
    private static let numeros =
        "\\d+(?:[.:,]\\d+)?|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|quince|veinte|treinta"

    /// Reemplaza solo si lo corregido y la corrección son del mismo tipo
    /// (día por día, mes por mes, número por número).
    static func aplicarCorrecciones(_ texto: String) -> String {
        let aviso = "\\s*[,.…]?\\s*(?:(?:no|ay|uy)\\s*,?\\s*)?(?:perdón|perdon|digo|mejor dicho|me equivoqué)\\s*[,.:…]?\\s*"
        var t = texto
        for tipo in [dias, meses, numeros] {
            let articulo = "(?:(?:el|los|las|a las|a la|en|de)\\s+)?"
            t = t.cambiar("(?i)(?<!\\p{L})(\(articulo))(?:\(tipo))(?!\\p{L})\(aviso)(\(articulo))(\(tipo))(?!\\p{L})") { g in
                // Se conserva el artículo original si la corrección no lo trae.
                (g[2].isEmpty ? g[1] : g[2].lowercased()) + g[3].lowercased()
            }
        }
        return t
    }

    // MARK: Comandos

    static func aplicarComandos(_ texto: String) -> String {
        texto
            .cambiar("(?i)[,.;]?\\s*(?<!\\p{L})(?:punto y aparte|nuevo párrafo)(?!\\p{L})[,.;]?\\s*", ".\n\n")
            .cambiar("(?i)[,;]?\\s*(?<!\\p{L})(?:nueva línea|salto de línea)(?!\\p{L})[,.;]?\\s*", "\n")
            .cambiar("^[.\\s]+", "")
    }

    // MARK: Signos

    private static let interrogativas =
        "qué|quién|quiénes|cómo|cuándo|dónde|adónde|cuál|cuáles|cuánto|cuánta|cuántos|cuántas|por qué|para qué|a qué|de qué|con quién"

    /// Agrega "¿" y "¡" cuando el modelo solo puso el de cierre. Si la
    /// pregunta empieza después de una coma ("Hola, Juan, cómo estás?"),
    /// abre ahí.
    static func abrirSignos(_ texto: String) -> String {
        var t = texto
        for (abre, cierra) in [("¿", "?"), ("¡", "!")] {
            t = t.cambiar("[^.!?…\\n]+\\\(cierra)") { g in
                let frase = g[0]
                if frase.contains(abre) { return frase }
                let espacios = String(frase.prefix { $0.isWhitespace })
                let cuerpo = String(frase.dropFirst(espacios.count))
                if abre == "¿", let r = cuerpo.range(
                    of: ",\\s+(?:y\\s+|pero\\s+)?(?:\(interrogativas))(?!\\p{L})",
                    options: [.regularExpression, .caseInsensitive]) {
                    let coma = cuerpo.index(after: r.lowerBound)
                    let resto = cuerpo[coma...].drop { $0.isWhitespace }
                    return espacios + cuerpo[..<coma] + " ¿" + resto
                }
                return espacios + abre + cuerpo
            }
        }
        return t
    }

    static func ordenarEspacios(_ texto: String) -> String {
        texto
            .cambiar("[ \\t]+", " ")
            .cambiar(" +([,.;:!?…])", "$1")
            .cambiar(",(?:\\s*,)+", ",")
            .cambiar(",\\s*([.;:!?])", "$1")
            .cambiar("([.!?])\\.(?!\\.)(?<!\\.\\.)", "$1")
            .cambiar("([¿¡]) +", "$1")
            .cambiar(" *\\n *", "\n")
            .cambiar("^[\\s,;:.]+", "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func mayusculas(_ texto: String) -> String {
        texto.cambiar("(^|(?<!\\.\\.)[.!?]\\s+|\\n)([¿¡\"“(]*)(\\p{Ll})") { $0[1] + $0[2] + $0[3].uppercased() }
    }
}

extension String {
    func cambiar(_ patron: String, _ plantilla: String) -> String {
        let re = try! NSRegularExpression(pattern: patron)
        return re.stringByReplacingMatches(in: self, range: NSRange(startIndex..., in: self), withTemplate: plantilla)
    }

    /// Reemplaza cada coincidencia por lo que devuelva `por`, que recibe los
    /// grupos (vacío si no participó).
    func cambiar(_ patron: String, por: ([String]) -> String) -> String {
        let re = try! NSRegularExpression(pattern: patron)
        var salida = "", desde = startIndex
        for m in re.matches(in: self, range: NSRange(startIndex..., in: self)) {
            guard let r = Range(m.range, in: self) else { continue }
            let grupos = (0..<m.numberOfRanges).map { i in
                Range(m.range(at: i), in: self).map { String(self[$0]) } ?? ""
            }
            salida += self[desde..<r.lowerBound] + por(grupos)
            desde = r.upperBound
        }
        return salida + self[desde...]
    }
}
