import SwiftUI
import UIKit
import CoreText

/// Estilo moderno en azules y celestes: títulos en Anton (gruesa y condensada),
/// tarjetas de vidrio translúcido, esquinas suaves y sin sombras duras.
enum Theme {
    static let fontName = "Anton-Regular"

    /// Celeste para acentos: títulos de sección, pestaña activa y botón principal.
    static let accent = Color(hex: 0x7DD3FC)
    /// Azul muy oscuro para texto sobre celeste.
    static let navy = Color(hex: 0x06204A)
    /// Tarjeta de vidrio: blanco al 8 % sobre el fondo azul.
    static let card = Color.white.opacity(0.08)
    static let cardBorder = Color.white.opacity(0.15)
    /// Texto secundario: celeste muy claro, se lee bien sobre el azul.
    static let sub = Color(hex: 0xCFE8FF)

    static let background = LinearGradient(
        colors: [Color(hex: 0x2A8BE8), Color(hex: 0x1659B8), Color(hex: 0x0B3478), Color(hex: 0x071F4D)],
        startPoint: .top, endPoint: .bottom)

    /// Registra la fuente que viene dentro de la app y ajusta la barra de navegación.
    static func setUp() {
        if let url = Bundle.main.url(forResource: "Anton-Regular", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }

        let nav = UINavigationBarAppearance()
        nav.configureWithTransparentBackground()
        let large = UIFont(name: fontName, size: 40) ?? .systemFont(ofSize: 34, weight: .black)
        let small = UIFont(name: fontName, size: 22) ?? .systemFont(ofSize: 17, weight: .bold)
        nav.largeTitleTextAttributes = [.font: large, .foregroundColor: UIColor.white]
        nav.titleTextAttributes = [.font: small, .foregroundColor: UIColor.white]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav

        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.configureWithDefaultBackground()
        tab.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        tab.backgroundColor = UIColor(red: 0.02, green: 0.10, blue: 0.23, alpha: 0.6)
        let tabFont = UIFont(name: fontName, size: 13) ?? .systemFont(ofSize: 11, weight: .bold)
        for item in [tab.stackedLayoutAppearance, tab.inlineLayoutAppearance, tab.compactInlineLayoutAppearance] {
            let off = UIColor(red: 0.62, green: 0.72, blue: 0.85, alpha: 0.8)
            let on = UIColor.white
            item.normal.titleTextAttributes = [.font: tabFont, .foregroundColor: off]
            item.selected.titleTextAttributes = [.font: tabFont, .foregroundColor: on]
            item.normal.iconColor = off
            item.selected.iconColor = on
        }
        // La pestaña activa lleva una píldora celeste detrás, para que se note bien dónde estás.
        tab.selectionIndicatorImage = pill(color: UIColor(red: 0.49, green: 0.83, blue: 0.99, alpha: 0.28),
                                           size: CGSize(width: 96, height: 50))
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
    }
}

/// Imagen de una píldora redondeada, estirable, para marcar la pestaña activa.
private func pill(color: UIColor, size: CGSize) -> UIImage {
    let image = UIGraphicsImageRenderer(size: size).image { _ in
        color.setFill()
        UIBezierPath(roundedRect: CGRect(origin: .zero, size: size).insetBy(dx: 4, dy: 2), cornerRadius: 14).fill()
    }
    return image.resizableImage(withCapInsets: UIEdgeInsets(top: 20, left: 20, bottom: 20, right: 20))
}

extension Color {
    /// Color a partir de un hex como 0xFFA41B.
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// La app es azul y celeste, pero cada bebida conserva su color propio
/// (cerveza ámbar, fernet cobre, vino magenta) en botones, números y gráficos.
/// Los gráficos de cada bebida usan tonos de su propio color.
enum Palette {
    static let cerveza = Color(hex: 0xFFA41B)   // ámbar
    static let fernet = Color(hex: 0xE8875A)    // cobre
    static let vino = Color(hex: 0xFF4D8D)      // magenta

    // Las categorías de cerveza van en tonos de ámbar, como su bebida.
    static let tirada = Color(hex: 0xFFA41B)
    static let industrial = Color(hex: 0xFFE0A3)

    static let vaso = Color(hex: 0xFFA41B)
    static let lata = Color(hex: 0xFFE0A3)
    static let botella = Color(hex: 0xD9730D)

    static let tinto = Color(hex: 0xFF4D8D)
    static let blanco = Color(hex: 0xF4E9A8)
    static let rosado = Color(hex: 0xFFB3CF)
}

/// Número que cuenta hacia arriba al aparecer y "rueda" los dígitos cuando cambia.
struct CountUpText: View {
    let value: Int
    @State private var shown = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text("\(shown)")
            .contentTransition(.numericText(value: Double(shown)))
            .onAppear {
                shown = 0
                update()
            }
            .onChange(of: value) { update() }
            .accessibilityLabel("\(value)")
    }

    private func update() {
        if reduceMotion {
            shown = value
        } else {
            withAnimation(.snappy(duration: 0.9)) { shown = value }
        }
    }
}

extension Font {
    /// La tipografía de títulos, números y botones. Escala con el tamaño de texto del sistema.
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom(Theme.fontName, size: size, relativeTo: style)
    }
}

extension DrinkType {
    /// Color del número grande en estadísticas (el mismo de los gráficos).
    var tileColor: Color { color }
}

extension BeerKind {
    var color: Color { self == .tirada ? Palette.tirada : Palette.industrial }
}

extension BeerContainer {
    var color: Color {
        switch self {
        case .vaso: Palette.vaso
        case .lata: Palette.lata
        case .botella: Palette.botella
        }
    }
}

extension WineGroup {
    var color: Color {
        switch self {
        case .tinto: Palette.tinto
        case .blanco: Palette.blanco
        case .otros: Palette.rosado
        }
    }
}

/// Encabezado de sección en celeste y mayúsculas.
struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.footnote.weight(.bold))
            .tracking(0.8)
            .foregroundStyle(Theme.accent)
    }
}

/// Botón en forma de píldora: relleno celeste para la acción principal o de vidrio para la secundaria.
struct PillButtonStyle: ButtonStyle {
    var prominent = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(prominent ? Theme.navy : .white)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(prominent ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Theme.card), in: Capsule())
            .overlay(Capsule().stroke(prominent ? .clear : Theme.cardBorder, lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

extension View {
    /// Fondo azul de toda la pantalla, también detrás de las listas.
    func gameBackground() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
    }
}
