import SwiftUI
import UIKit

struct BienvenidaView: View {
    @EnvironmentObject private var p: Preparacion
    @Environment(\.scenePhase) private var fase
    var terminar: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Rayos(nivel: 0.8)
                    .stroke(Color.sol, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .overlay { Circle().fill(Color.sol).padding(24) }
                    .frame(width: 120, height: 120)
                    .accessibilityHidden(true)
                Text("Hablá.\nDecilo lo escribe.").font(.largeTitle.weight(.heavy))
                Text("En cualquier app, en español y sin que tu voz salga del iPhone.")
                    .font(.title3).foregroundStyle(Color.suave)

                Paso(numero: 1, titulo: "Dejame escucharte", detalle: "Solo mientras dictás.",
                     listo: p.microfono == .granted, boton: p.microfono == .denied ? "Abrir Ajustes" : "Permitir micrófono") {
                    if p.microfono == .denied { abrirAjustes() } else { Task { await p.pedirMicrofono() } }
                }
                Paso(numero: 2, titulo: "Descargá la voz", detalle: detalleVoz, listo: p.voz == .lista,
                     avance: avance, boton: "Descargar") { Task { await p.descargar() } }
                Paso(numero: 3, titulo: "Sumá el teclado",
                     detalle: "En Ajustes: General, Teclado, Teclados, Añadir nuevo teclado, Decilo. Después tocalo y activá Permitir acceso total.",
                     listo: false, boton: "Abrir Ajustes", accion: abrirAjustes)

                Button(action: terminar) {
                    Text("Empezar").font(.headline).frame(maxWidth: .infinity).frame(height: 54)
                        .background(Color.sol, in: Capsule()).foregroundStyle(Color.tinta)
                }
                .disabled(p.voz != .lista || p.microfono != .granted)
                .opacity(p.voz == .lista && p.microfono == .granted ? 1 : 0.45)
            }
            .padding(24)
        }
        .foregroundStyle(Color.texto)
        .background(Color.cielo.ignoresSafeArea())
        .onChange(of: fase) { _, f in if f == .active { p.actualizar() } }
    }

    private var avance: Double? { if case .bajando(let f) = p.voz { f } else { nil } }
    private var detalleVoz: String {
        switch p.voz {
        case .fallo(let m): m
        case .bajando(let f): "\(Int(f * 100)) %. Dejá la app abierta."
        default: "Una sola vez, unos 630 MB. Después anda sin internet."
        }
    }
    private func abrirAjustes() {
        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
    }
}

private struct Paso: View {
    var numero: Int
    var titulo: String
    var detalle: String
    var listo: Bool
    var avance: Double?
    var boton: String
    var accion: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Group { if listo { Image(systemName: "checkmark") } else { Text("\(numero)") } }
                .font(.headline.weight(.heavy)).foregroundStyle(Color.tinta)
                .frame(width: 36, height: 36).background(Color.sol, in: Circle())
            VStack(alignment: .leading, spacing: 8) {
                Text(titulo).font(.headline)
                Text(detalle).font(.subheadline).foregroundStyle(Color.suave)
                if let avance { ProgressView(value: avance).tint(Color.sol) } else if !listo {
                    Button(boton, action: accion).font(.subheadline.weight(.bold)).frame(minHeight: 44)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.nube, in: RoundedRectangle(cornerRadius: 22))
    }
}
