import SwiftUI

struct TecladoView: View {
    @ObservedObject var dictado: Dictado
    @ObservedObject var teclas: Teclas
    @State private var letras = false

    var body: some View {
        Group {
            if letras || !teclas.accesoTotal {
                LetrasView(teclas: teclas, volver: teclas.accesoTotal ? { letras = false } : nil)
            } else {
                voz
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        .background(Color.cielo)
        .fontDesign(.rounded)
    }

    private var voz: some View {
        VStack(spacing: 4) {
            estado.frame(height: 32)
            BotonSol(estado: dictado.estado, nivel: dictado.nivel) { dictado.tocar() }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            HStack(spacing: 6) {
                if teclas.muestraGlobo {
                    Tecla(simbolo: "globe", nombre: "Cambiar de teclado", ancho: 48) { teclas.otroTeclado() }
                }
                Tecla(texto: "ABC", nombre: "Escribir con letras", ancho: 60) { letras = true }
                Tecla(texto: "espacio", nombre: "Espacio") { teclas.escribir(" ") }
                TeclaBorrar { teclas.borrar() }
                Tecla(simbolo: "return", nombre: "Intro", ancho: 52) { teclas.escribir("\n") }
            }
            .frame(height: 46)
        }
    }

    @ViewBuilder private var estado: some View {
        switch dictado.estado {
        case .listo:
            if let aviso = dictado.aviso {
                Text(aviso).leyenda()
            } else if teclas.ultimo != nil {
                Button { teclas.deshacer() } label: {
                    Label("Deshacer", systemImage: "arrow.uturn.backward")
                        .font(.subheadline.weight(.bold)).foregroundStyle(Color.texto)
                        .padding(.horizontal, 14).frame(height: 32)
                        .background(Color.nube, in: Capsule())
                }
            } else {
                Text("Tocá el sol y decilo").leyenda()
            }
        case .preparando: Text("Un segundo…").leyenda()
        case .escuchando:
            HStack(spacing: 6) {
                Text("Te escucho")
                if let inicio = dictado.inicio { Text(inicio, style: .timer).monospacedDigit() }
            }
            .leyenda()
        case .escribiendo: Text("Escribiendo…").leyenda()
        }
    }
}

private extension View {
    func leyenda() -> some View {
        font(.subheadline.weight(.semibold)).foregroundStyle(Color.suave).lineLimit(1).minimumScaleFactor(0.7)
    }
}

/// Teclado de letras: funciona siempre, también sin acceso total.
struct LetrasView: View {
    @ObservedObject var teclas: Teclas
    var volver: (() -> Void)?
    @State private var numeros = false
    @State private var tilde = false

    private static let abc = [Array("qwertyuiop"), Array("asdfghjklñ"), Array("zxcvbnm")]
    private static let num = [Array("1234567890"), Array("-/:;()$&@\""), Array(".,¿?¡!'")]
    private static let tildes: [Character: String] = ["a": "á", "e": "é", "i": "í", "o": "ó", "u": "ú"]

    var body: some View {
        let filas = numeros ? Self.num : Self.abc
        VStack(spacing: 8) {
            if volver == nil {
                Text("Para dictar, activá el acceso total en Ajustes").leyenda()
            }
            fila(filas[0])
            fila(filas[1])
            HStack(spacing: 5) {
                if !numeros {
                    Tecla(simbolo: teclas.mayuscula ? "shift.fill" : "shift", nombre: "Mayúscula", ancho: 40) {
                        teclas.mayuscula.toggle()
                    }
                }
                fila(filas[2])
                if !numeros {
                    Tecla(texto: "´", nombre: "Tilde", ancho: 32, activa: tilde) { tilde.toggle() }
                }
                TeclaBorrar { teclas.borrar() }
            }
            HStack(spacing: 5) {
                if teclas.muestraGlobo {
                    Tecla(simbolo: "globe", nombre: "Cambiar de teclado", ancho: 44) { teclas.otroTeclado() }
                }
                Tecla(texto: numeros ? "ABC" : "123", nombre: numeros ? "Letras" : "Números", ancho: 52) { numeros.toggle() }
                if let volver {
                    Tecla(simbolo: "mic.fill", nombre: "Dictar", ancho: 52, activa: true, accion: volver)
                }
                Tecla(texto: "espacio", nombre: "Espacio") { teclas.escribir(" "); teclas.actualizar() }
                Tecla(simbolo: "return", nombre: "Intro", ancho: 52) { teclas.escribir("\n"); teclas.actualizar() }
            }
        }
    }

    private func fila(_ letras: [Character]) -> some View {
        HStack(spacing: 5) {
            ForEach(letras, id: \.self) { c in
                let base = tilde ? (Self.tildes[c] ?? String(c)) : String(c)
                let s = teclas.mayuscula && !numeros ? base.uppercased() : base
                Tecla(texto: s, nombre: s) {
                    teclas.escribir(s)
                    tilde = false
                    teclas.mayuscula = false
                }
            }
        }
    }
}

struct Tecla: View {
    var texto: String?
    var simbolo: String?
    var nombre: String
    var ancho: CGFloat?
    var activa = false
    var accion: () -> Void

    init(texto: String? = nil, simbolo: String? = nil, nombre: String, ancho: CGFloat? = nil,
         activa: Bool = false, accion: @escaping () -> Void) {
        self.texto = texto
        self.simbolo = simbolo
        self.nombre = nombre
        self.ancho = ancho
        self.activa = activa
        self.accion = accion
    }

    var body: some View {
        Button(action: accion) {
            Group {
                if let simbolo { Image(systemName: simbolo) } else { Text(texto ?? "") }
            }
            .font(.system(size: (texto?.count ?? 0) == 1 ? 22 : 16, weight: .semibold, design: .rounded))
            .foregroundStyle(activa ? Color.tinta : Color.texto)
            .frame(maxWidth: ancho ?? .infinity, maxHeight: .infinity)
            .background(activa ? Color.sol : Color.nube, in: RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(Hundir())
        .frame(width: ancho)
        .accessibilityLabel(nombre)
    }
}

/// Borra al tocar y sigue borrando si se mantiene apretada.
struct TeclaBorrar: View {
    var accion: () -> Void
    @State private var repite: Task<Void, Never>?

    var body: some View {
        Image(systemName: "delete.left")
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(Color.texto)
            .frame(width: 46)
            .frame(maxHeight: .infinity)
            .background(Color.nube, in: RoundedRectangle(cornerRadius: 9))
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard repite == nil else { return }
                    accion()
                    repite = Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(400))
                        while !Task.isCancelled {
                            accion()
                            try? await Task.sleep(for: .milliseconds(90))
                        }
                    }
                }
                .onEnded { _ in repite?.cancel(); repite = nil })
            .onDisappear { repite?.cancel(); repite = nil }
            .accessibilityElement()
            .accessibilityLabel("Borrar")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { accion() }
    }
}
