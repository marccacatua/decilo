import DeciloTexto
import SwiftUI

struct PalabrasView: View {
    @State private var palabras = Ajustes.palabras
    @State private var nueva = ""
    @State private var alias = ""

    var body: some View {
        List {
            Section {
                TextField("Cómo se escribe", text: $nueva)
                TextField("Cómo suena, si lo escribe mal (opcional)", text: $alias)
                Button("Agregar") {
                    let oidos = alias.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                    palabras.insert(Palabra(nueva.trimmingCharacters(in: .whitespaces), seEscucha: oidos), at: 0)
                    nueva = ""
                    alias = ""
                }
                .disabled(nueva.trimmingCharacters(in: .whitespaces).isEmpty)
            } footer: {
                Text("Nombres, siglas y marcas. Por ejemplo: WhatsApp, que suena “wasap”.")
            }
            Section {
                ForEach(palabras) { p in
                    VStack(alignment: .leading) {
                        Text(p.escrita).font(.headline)
                        if !p.seEscucha.isEmpty {
                            Text("Suena: " + p.seEscucha.joined(separator: ", ")).font(.subheadline).foregroundStyle(Color.suave)
                        }
                    }
                }
                .onDelete { palabras.remove(atOffsets: $0) }
            }
        }
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .scrollContentBackground(.hidden)
        .background(Color.cielo.ignoresSafeArea())
        .navigationTitle("Tus palabras")
        .onChange(of: palabras) { _, p in Ajustes.palabras = p }
    }
}
