# ¿Cuánto tomé? 🍺🥃

App de iOS para contar cuántas cervezas, fernets y copas de vino tomás en el año.

## Qué hace

- **Contar**: tres botones grandes, `+1 Cerveza`, `+1 Fernet` y `+1 Vino`. Al sumar una copa de vino elegís la variedad (malbec, cabernet sauvignon, bonarda, cabernet franc, syrah, merlot, pinot noir, blend, torrontés, chardonnay, sauvignon blanc, rosado o espumante). Al sumar una cerveza elegís el tamaño (pinta; lata de 269, 354, 473 o 710 ml; porrón de 330 ml o botella de 710 ml o 1 litro) y el tipo (tirada/artesanal o industrial, con la marca). La app recuerda lo último que elegiste y tiene un botón "Otra …" para repetirlo de un toque. También muestra lo de hoy, lo del año (con litros) y deja deshacer el último toque.
- **Historial**: todas las entradas agrupadas por día, por ejemplo "Lata 473 ml · Imperial", "Pinta · Tirada" o "Copa · Malbec". Deslizá para borrar. Con el `+` cargás algo que te olvidaste (con fecha, hora y cantidad).
- **Estadísticas**: total del año por bebida, litros de cerveza, promedio por semana, el mes más fuerte, tirada vs. industrial, cuántas de vaso, lata y botella, cuántas de cada tamaño, las marcas que más tomás, las variedades de vino (tinto, blanco, rosado y espumante), un gráfico de barras por mes y la tabla mes a mes. Podés elegir el año.

Para los litros, una pinta cuenta como 500 ml, una copa de vino como 150 ml y el resto según su tamaño.

Todo se guarda en el teléfono con SwiftData. No hay cuentas ni servidor.

**Estilo:** moderno, en azules y celestes, con tarjetas de vidrio translúcido. Cada bebida conserva su color (cerveza ámbar, fernet cobre, vino magenta) y la pestaña activa se marca con una píldora celeste, los números cuentan hacia arriba y las barras crecen al entrar a Estadísticas. Los títulos usan [Anton](https://fonts.google.com/specimen/Anton), una tipografía gratuita (licencia OFL, incluida en `CuantoTome/Fonts`) parecida a la de Fortnite.

## Estructura

```
project.yml                  Definición del proyecto (XcodeGen)
CuantoTome/
  CuantoTomeApp.swift        Punto de entrada
  Theme.swift                Colores, tipografía y estilo de botones
  Fonts/                     Tipografía Anton y su licencia
  Models/DrinkEntry.swift    Modelo guardado (tipo, fecha, cantidad)
  Models/DrinkStats.swift    Cálculos de totales y estadísticas
  Views/ContentView.swift    Pestañas
  Views/CounterView.swift    Botones +1
  Views/HistoryView.swift    Historial
  Views/AddEntryView.swift   Elegir tamaño/tipo/marca y carga manual
  Views/StatsView.swift      Estadísticas y gráfico
CuantoTomeTests/             Tests de las estadísticas
.github/workflows/build.yml  Compila y corre los tests en un Mac de GitHub
```

Requiere iOS 17 o más nuevo.

## Cómo compilarla

Las apps de iOS solo se compilan con Xcode, que corre únicamente en macOS. Desde Windows hay estas opciones:

1. **Una Mac prestada o propia** (lo más simple). Instalá Xcode desde la App Store y después:
   ```
   brew install xcodegen
   cd CuantoTome
   xcodegen generate
   open CuantoTome.xcodeproj
   ```
   Enchufá el iPhone, elegí tu Apple ID en *Signing & Capabilities* y dale ▶︎. Con un Apple ID gratis la app dura 7 días en el teléfono y hay que reinstalarla; con la cuenta de desarrollador paga (USD 99/año) dura un año y podés usar TestFlight.
2. **Mac en la nube** (MacinCloud, MacStadium, AWS EC2 Mac, etc.). Te conectás por escritorio remoto y hacés lo mismo que en el punto 1.
3. **GitHub Actions** (gratis en repos públicos). Si subís esto a GitHub, el workflow incluido compila la app y corre los tests en un Mac de GitHub en cada push. Sirve para saber que todo compila. Para instalarla en el iPhone desde ahí hace falta la cuenta de desarrollador paga y configurar firma + TestFlight.
