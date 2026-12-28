# Decilo

Teclado de dictado para iPhone, en español. Tocás el sol, hablás y el texto aparece en la app donde estés. La voz se procesa dentro del teléfono. Gratis, con propina opcional.

**Estado: 0.1. Compila en GitHub Actions, pero todavía no se probó en un iPhone.** Las pruebas automáticas cubren solo la limpieza de texto (`Texto/`).

## Probarla en tu iPhone

Necesitás una Mac con un Xcode que soporte la versión de iOS de tu iPhone, y [Homebrew](https://brew.sh).

1. En `project.yml`, cambiá `com.example` por un prefijo tuyo, por ejemplo `com.tunombre`.
2. En la carpeta del proyecto: `brew install xcodegen && xcodegen generate && open Decilo.xcodeproj`
3. En Xcode, en *Signing & Capabilities*, elegí tu equipo en los dos targets: `Decilo` y `DeciloTeclado`.
4. Conectá el iPhone y tocá ▶.
5. En la app, permití el micrófono y descargá la voz (unos 630 MB).
6. En Ajustes, General, Teclado, Teclados, Añadir nuevo teclado, elegí Decilo. Tocalo y activá *Permitir acceso total*.

La primera carga del modelo puede tardar alrededor de un minuto.

## Qué hay en cada carpeta

| Carpeta | Qué tiene |
|---|---|
| `Texto/` | Limpieza en español: muletillas, repeticiones, correcciones, signos y vocabulario por sonido. Pruebas: `swift test --package-path Texto` |
| `Compartido/` | Modelo de voz, ajustes y el botón del sol |
| `Teclado/` | El teclado: dictado, letras y micrófono |
| `App/` | Bienvenida, dictado en la app, tus palabras, ajustes y propina |

## Riesgos conocidos

- El teclado graba a través de WebKit, porque iOS no les da micrófono a los teclados. Apple no documenta esa vía: puede rechazarla en la revisión o cerrarla en otra versión de iOS.
- Parakeet Ultra no está medido dentro del límite de memoria de un teclado. Si no entra, en `Compartido/Compartido.swift` se cambia `.ultra` por `.v3`.
- Las propinas no aparecen hasta crear en App Store Connect dos compras consumibles: `<prefijo>.decilo.propina1` y `<prefijo>.decilo.propina2`.
- Falta el ícono de la app.

Licencias de terceros: `TERCEROS.md`.
