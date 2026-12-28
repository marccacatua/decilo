import DeciloTexto
import StoreKit
import SwiftUI

struct AjustesView: View {
    @State private var o = Ajustes.opciones

    var body: some View {
        List {
            Section("Al escribir") {
                Toggle("Sacar “eh”, “este” y “o sea”", isOn: $o.muletillas)
                Toggle("Sacar palabras repetidas", isOn: $o.repeticiones)
                Toggle("Entender “no, perdón, el miércoles”", isOn: $o.correcciones)
                Toggle("Obedecer “punto y aparte” y “nueva línea”", isOn: $o.comandos)
            }
            .tint(.green)
            PropinaView()
            Section("Privacidad") {
                Text("Tu voz y tus textos no salen del iPhone. Decilo no tiene cuentas, publicidad ni estadísticas. Usa internet solo para descargar la voz una vez y para las propinas.")
                    .font(.subheadline)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.cielo.ignoresSafeArea())
        .navigationTitle("Ajustes")
        .onChange(of: o) { _, nuevas in Ajustes.opciones = nuevas }
    }
}

/// Propinas con compra integrada, la vía que Apple prevé. No desbloquean nada.
struct PropinaView: View {
    @State private var productos: [Product] = []
    @State private var gracias = false

    private static let ids = ["propina1", "propina2"].map { (Bundle.main.bundleIdentifier ?? "") + "." + $0 }

    var body: some View {
        Section {
            if gracias {
                Label("¡Gracias! Decilo sigue gratis por gente como vos.", systemImage: "sun.max.fill")
            } else {
                ForEach(productos) { p in
                    Button { Task { await dejar(p) } } label: {
                        HStack { Text(p.displayName); Spacer(); Text(p.displayPrice).bold() }
                    }
                }
            }
        } header: {
            Text("Invitame un café")
        } footer: {
            Text("Decilo es gratis y completo. Si te sirve, podés dejar una propina. No cambia nada en la app.")
        }
        .task {
            productos = ((try? await Product.products(for: Self.ids)) ?? []).sorted { $0.price < $1.price }
            for await r in Transaction.updates { if case .verified(let t) = r { await t.finish() } }
        }
    }

    private func dejar(_ p: Product) async {
        guard case .success(.verified(let t))? = try? await p.purchase() else { return }
        await t.finish()
        gracias = true
    }
}
