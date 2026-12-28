// La identidad de Decilo: un sol cuyos rayos son el medidor de voz.
import SwiftUI
import UIKit

extension Color {
    static let sol = Color(red: 1, green: 0.78, blue: 0.18)
    static let tinta = Color(red: 0.07, green: 0.15, blue: 0.25)
    static let cielo = par(claro: (0.81, 0.91, 0.97), oscuro: (0.06, 0.12, 0.20))
    static let nube = par(claro: (1, 1, 1), oscuro: (0.12, 0.20, 0.31))
    static let texto = par(claro: (0.07, 0.15, 0.25), oscuro: (0.93, 0.96, 0.99))
    static let suave = par(claro: (0.25, 0.35, 0.46), oscuro: (0.70, 0.79, 0.88))

    private static func par(claro: (Double, Double, Double), oscuro: (Double, Double, Double)) -> Color {
        Color(UIColor { t in
            let c = t.userInterfaceStyle == .dark ? oscuro : claro
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }
}

enum Estado: Equatable { case listo, preparando, escuchando, escribiendo }

struct Rayos: Shape {
    var nivel: Double
    var animatableData: Double {
        get { nivel }
        set { nivel = newValue }
    }

    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY), radio = min(r.width, r.height) / 2
        for i in 0..<16 {
            let a = Double(i) / 16 * 2 * .pi
            // Largos alternados, como el Sol de Mayo.
            let fuerza = i.isMultiple(of: 2) ? 1.0 : 0.6
            let desde = radio * 0.72, hasta = desde + radio * (0.07 + 0.21 * nivel * fuerza)
            p.move(to: CGPoint(x: c.x + cos(a) * desde, y: c.y + sin(a) * desde))
            p.addLine(to: CGPoint(x: c.x + cos(a) * hasta, y: c.y + sin(a) * hasta))
        }
        return p
    }
}

struct BotonSol: View {
    var estado: Estado
    var nivel: Double
    var tamano: CGFloat = 156
    var accion: () -> Void

    @Environment(\.accessibilityReduceMotion) private var quieto
    @State private var girando = false

    private var ocupado: Bool { estado == .preparando || estado == .escribiendo }

    var body: some View {
        Button(action: accion) {
            ZStack {
                Rayos(nivel: estado == .escuchando ? max(0.15, nivel) : 0.15)
                    .stroke(Color.sol, style: StrokeStyle(lineWidth: tamano * 0.045, lineCap: .round))
                    .rotationEffect(.degrees(girando ? 360 : 0))
                    .animation(girando ? .linear(duration: 5).repeatForever(autoreverses: false) : .default, value: girando)
                    .animation(.easeOut(duration: 0.1), value: nivel)
                Circle().fill(Color.sol).frame(width: tamano * 0.62, height: tamano * 0.62)
                Image(systemName: icono)
                    .font(.system(size: tamano * 0.22, weight: .bold))
                    .foregroundStyle(Color.tinta)
                    .contentTransition(.symbolEffect(.replace))
            }
            .frame(width: tamano, height: tamano)
            .contentShape(Circle())
        }
        .buttonStyle(Hundir())
        .accessibilityLabel(estado == .escuchando ? "Terminar" : "Dictar")
        .onAppear { girando = ocupado && !quieto }
        .onChange(of: ocupado) { _, o in girando = o && !quieto }
    }

    private var icono: String {
        switch estado {
        case .listo: "mic.fill"
        case .preparando: "hourglass"
        case .escuchando: "checkmark"
        case .escribiendo: "text.cursor"
        }
    }
}

struct Hundir: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}
