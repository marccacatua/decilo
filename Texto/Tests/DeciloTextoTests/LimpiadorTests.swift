import XCTest
@testable import DeciloTexto

final class LimpiadorTests: XCTestCase {
    private func ver(_ entra: String, _ sale: String, _ v: [Palabra] = [], linea: UInt = #line) {
        XCTAssertEqual(Limpiador.limpiar(entra, vocabulario: v), sale, line: linea)
    }

    func testMuletillas() {
        ver("Eh, bueno, este, quería decirte que sí.", "Bueno, quería decirte que sí.")
        ver("Quería, ehh, preguntarte algo.", "Quería, preguntarte algo.")
        ver("Esteee, no sé.", "No sé.")
        ver("Mmm, puede ser.", "Puede ser.")
        ver("Llego tarde, o sea, a las diez.", "Llego tarde, a las diez.")
    }

    func testLoQueNoEsMuletilla() {
        for frase in ["Este informe está listo.", "Me gusta este.", "O sea que no viene.", "Qué lindo, ¿eh?",
                      "¡Eh, vos!", "Hablé con Emma.", "El tema es este: no hay plata.", "Dejé el auto en el este."] {
            ver(frase, frase)
        }
    }

    func testRepeticiones() {
        ver("Creo que que la la reunión es mañana.", "Creo que la reunión es mañana.")
        ver("No, no, está muy muy bien. Sí, sí.", "No, no, está muy muy bien. Sí, sí.")
        ver("Pasame la lapicera.", "Pasame la lapicera.")
    }

    func testCorrecciones() {
        ver("Nos vemos el martes, no, perdón, el miércoles.", "Nos vemos el miércoles.")
        ver("Nos vemos el martes no perdón el miércoles a la tarde.", "Nos vemos el miércoles a la tarde.")
        ver("Llego a las 8, digo, 9.", "Llego a las 9.")
        ver("Es en marzo, mejor dicho, abril.", "Es en abril.")
        ver("Perdón, no llego el martes.", "Perdón, no llego el martes.")
        ver("No puedo el martes. Perdón, Juan.", "No puedo el martes. Perdón, Juan.")
        ver("Te digo dos cosas.", "Te digo dos cosas.")
    }

    func testEjemploDelDiseno() {
        ver("Eh, hola, Juan. Este, nos vemos el martes, no, perdón, el miércoles a las 9. Podés?",
            "Hola, Juan. Nos vemos el miércoles a las 9. ¿Podés?")
    }

    func testSignos() {
        ver("Hola, Juan, cómo estás?", "Hola, Juan, ¿cómo estás?")
        ver("Mañana no llego. Podemos pasarla al jueves?", "Mañana no llego. ¿Podemos pasarla al jueves?")
        ver("Qué bueno!", "¡Qué bueno!")
        ver("¿Venís? Dale!", "¿Venís? ¡Dale!")
    }

    func testComandos() {
        ver("Hola, Juan. Punto y aparte. Te mando el informe.", "Hola, Juan.\n\nTe mando el informe.")
        ver("Leche nueva línea pan nueva línea huevos", "Leche\nPan\nHuevos")
    }

    func testDetalles() {
        ver("", "")
        ver("   ", "")
        ver("Eh.", "")
        ver("Son 3.5 kilos.", "Son 3.5 kilos.")
        ver("Bueno... no sé.", "Bueno... no sé.")
        ver("El pingüino comió ñandú.", "El pingüino comió ñandú.")
    }

    func testVocabulario() {
        ver("Hablé con jimena por wasap.", "Hablé con Ximena por WhatsApp.",
            [Palabra("Ximena", seEscucha: ["jimena"]), Palabra("WhatsApp", seEscucha: ["wasap"])])
        ver("Lo ve Yésica Balbuena.", "Lo ve Llésica Valbuena.", [Palabra("Llésica"), Palabra("Valbuena")])
        ver("Subilo a git hub hoy.", "Subilo a GitHub hoy.", [Palabra("GitHub")])
        ver("Mandalo a la kpi.", "Mandalo a la KPI.", [Palabra("KPI")])
        ver("Pasaron muchos años.", "Pasaron muchos años.", [Palabra("Anos")])
        ver("Hoy vino. Ayer no.", "Hoy vino. Ayer no.", [Palabra("Binoayer")])
    }
}
