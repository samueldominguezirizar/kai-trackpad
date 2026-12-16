import AppKit

// Tests de la detección de zonas. Se compilan junto a Sources/Model.swift.
var failures = 0
var total = 0

func expect(_ name: String, _ got: Zone?, _ want: Zone?) {
    total += 1
    if got != want {
        failures += 1
        print("✗ \(name): esperado \(want.map { "\($0)" } ?? "nil"), obtenido \(got.map { "\($0)" } ?? "nil")")
    } else {
        print("✓ \(name)")
    }
}

let t: (Zone) -> Float = { $0.threshold }

expect("borde izquierdo, deslizamiento vertical",
       Zone.at(0.02, 0.5, dx: 0.004, dy: 0.10, threshold: t), .left)
expect("borde derecho, deslizamiento vertical",
       Zone.at(0.98, 0.5, dx: -0.004, dy: 0.10, threshold: t), .right)
expect("borde superior, deslizamiento horizontal",
       Zone.at(0.5, 0.96, dx: 0.10, dy: 0.01, threshold: t), .top)
expect("borde inferior, deslizamiento horizontal",
       Zone.at(0.5, 0.03, dx: 0.10, dy: 0.01, threshold: t), .bottom)
expect("esquina inferior izquierda",
       Zone.at(0.03, 0.03, dx: 0.004, dy: 0.10, threshold: t), .desktopCorner)
expect("esquina inferior derecha",
       Zone.at(0.97, 0.03, dx: 0.004, dy: 0.10, threshold: t), .corner)

expect("centro del trackpad no dispara nada",
       Zone.at(0.5, 0.5, dx: 0.20, dy: 0.20, threshold: t), nil)
expect("recorrido corto no dispara",
       Zone.at(0.02, 0.5, dx: 0.002, dy: 0.03, threshold: t), nil)
expect("deslizamiento horizontal en el borde izquierdo no dispara",
       Zone.at(0.02, 0.5, dx: 0.20, dy: 0.01, threshold: t), nil)
expect("deslizamiento vertical en el borde superior no dispara",
       Zone.at(0.5, 0.96, dx: 0.01, dy: 0.20, threshold: t), nil)
expect("umbral alto respetado",
       Zone.at(0.5, 0.96, dx: 0.10, dy: 0.01, threshold: { _ in 0.20 }), nil)

total += 1
if Action.brightness.continuous && Action.volume.continuous && !Action.tracks.continuous {
    print("✓ continuas: brillo y volumen")
} else {
    failures += 1
    print("✗ continuas: brillo y volumen")
}

total += 1
if Zone.allCases.count == 6 && Zone.allCases.allSatisfy({ !$0.caption.isEmpty && !$0.symbol.isEmpty }) {
    print("✓ seis zonas con etiqueta e icono")
} else {
    failures += 1
    print("✗ seis zonas con etiqueta e icono")
}

total += 1
if Action.allCases.count == 9 {
    print("✓ nueve acciones")
} else {
    failures += 1
    print("✗ nueve acciones")
}

total += 1
if Action.play.mediaCommand == 2 && Action.next.mediaCommand == 4 && Action.previous.mediaCommand == 5
    && Action.tracks.mediaCommand == nil && Action.volume.mediaCommand == nil {
    print("✓ comandos de medios: play=2, next=4, previous=5; el resto no envía comando")
} else {
    failures += 1
    print("✗ comandos de medios")
}

total += 1
if Action.tracks.mediaTarget(positive: true) == .next && Action.tracks.mediaTarget(positive: false) == .previous
    && Action.play.mediaTarget(positive: true) == .play && Action.next.mediaTarget(positive: false) == .next {
    print("✓ «Pistas» se resuelve por dirección: derecha = siguiente, izquierda = anterior")
} else {
    failures += 1
    print("✗ resolución de «Pistas»")
}

total += 1
if Version("v1.3.1") > Version("1.3.0") && Version("1.4") > Version("1.3.9")
    && !(Version("1.3.0") > Version("1.3.0")) && Version("2.0.0") > Version("1.9.9")
    && Version("1.3.1-beta") == Version("1.3.1") {
    print("✓ comparación de versiones: 1.3.1 > 1.3.0, 1.4 > 1.3.9, prefijo v y sufijos ignorados")
} else {
    failures += 1
    print("✗ comparación de versiones")
}

print("")
print(failures == 0 ? "\(total) pruebas correctas" : "\(failures) de \(total) pruebas fallaron")
exit(failures == 0 ? 0 : 1)
