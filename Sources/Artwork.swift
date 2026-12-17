import SwiftUI

struct Artwork: View {
  var body: some View {
    ZStack {
      Color(red: 0.028, green: 0.047, blue: 0.085)
      RadialGradient(
        colors: [mint.opacity(0.31), .clear], center: UnitPoint(x: 0.02, y: 0.36), startRadius: 0,
        endRadius: 350)
      RadialGradient(
        colors: [Color.indigo.opacity(0.52), .clear], center: UnitPoint(x: 0.98, y: 0.28),
        startRadius: 0, endRadius: 380)
      RadialGradient(
        colors: [violet.opacity(0.16), .clear], center: UnitPoint(x: 0.63, y: 1.18), startRadius: 0,
        endRadius: 330)
      Canvas { context, size in
        for side in 0...1 {
          let color = side == 0 ? mint : violet
          let left = side == 0
          let x = left ? 0.0 : size.width
          let sign = left ? 1.0 : -1.0
          for layer in 0..<2 {
            for strand in 0..<52 {
              let t = Double(strand) / 51
              let k = layer == 0 ? 1.0 : -0.62
              let base = 168.0 + Double(layer) * 23 + (left ? 0 : 12)
              var p = Path()
              p.move(to: CGPoint(x: x, y: base + (80 * t - 20) * k))
              p.addCurve(
                to: CGPoint(x: x + sign * 350, y: base + 4),
                control1: CGPoint(x: x + sign * (75 + 88 * t), y: base + k * (-185 + 110 * t)),
                control2: CGPoint(x: x + sign * (103 + 115 * t), y: base + k * (187 - 155 * t)))
              let alpha = (0.32 + 0.66 * pow(t, 6)) * (layer == 0 ? 1 : 0.56)
              let gradient = Gradient(colors: [
                color.opacity(alpha), color.opacity(alpha * 0.85), color.opacity(0.035), .clear,
              ])
              context.stroke(
                p,
                with: .linearGradient(
                  gradient, startPoint: CGPoint(x: x, y: 0),
                  endPoint: CGPoint(x: x + sign * 350, y: 0)), lineWidth: strand == 51 ? 1.7 : 0.65)
            }
          }
        }
      }
    }.accessibilityHidden(true).ignoresSafeArea()
  }
}

struct Peaks: View {
  let peaks: [Double]
  let color: Color
  let played: Double
  var body: some View {
    Canvas { context, size in
      let width = size.width / CGFloat(max(1, peaks.count))
      let peak = max(peaks.max() ?? 0, 0.001)
      for (i, value) in peaks.enumerated() {
        let h = max(2, size.height * pow(value / peak, 0.68))
        let x = CGFloat(i) * width
        let rect = CGRect(x: x, y: (size.height - h) / 2, width: max(1, width * 0.6), height: h)
        context.fill(
          Path(roundedRect: rect, cornerRadius: 1),
          with: .color(color.opacity(played == 0 || x < played * size.width ? 0.95 : 0.38)))
      }
    }.accessibilityHidden(true)
  }
}
