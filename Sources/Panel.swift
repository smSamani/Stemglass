import AVFoundation
import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct Panel: View {
  @ObservedObject var s: Studio
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  var header: some View {
    HStack(spacing: 9) {
      Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 38, height: 38)
        .accessibilityHidden(true)
      Text("Stemglass").font(.system(size: 20, weight: .semibold, design: .rounded))
      Spacer()
      Label("On-device audio", systemImage: "lock.fill").font(.system(size: 12, weight: .medium))
        .foregroundStyle(.white.opacity(0.83))
    }
  }
  var input: some View {
    VStack(spacing: 12) {
      Image(systemName: s.source == nil ? "waveform.badge.plus" : "waveform")
        .font(.system(size: 34, weight: .medium)).foregroundStyle(mint)
        .frame(width: 78, height: 78)
        .glassEffect(.regular.tint(mint.opacity(0.13)), in: .circle)
        .scaleEffect(s.over ? 1.09 : 1)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: s.over)
        .accessibilityHidden(true)
      Text(s.over ? "Drop to open" : s.source?.lastPathComponent ?? "Drop a song here")
        .font(.system(size: 30, weight: .semibold, design: .rounded)).lineLimit(1).truncationMode(
          .middle
        ).frame(maxWidth: 570)
      if !s.busy {
        Text(
          s.source == nil
            ? "Split vocals and instruments into separate tracks."
            : "Ready to separate into two stereo WAV files."
        )
        .foregroundStyle(.white.opacity(0.79)).font(.system(size: 15))
        Button(action: s.choose) {
          Label(s.source == nil ? "Choose a song" : "Change song", systemImage: "folder").font(
            .system(size: 14, weight: .semibold)
          ).padding(.horizontal, 10).frame(height: 27)
        }.buttonStyle(.glass).controlSize(.large).padding(.top, 6)
      }
    }.frame(maxWidth: .infinity)
  }
  func model(_ fast: Bool, _ title: String, _ subtitle: String) -> some View {
    let selected = s.fast == fast
    return Button {
      s.fast = fast
    } label: {
      HStack(spacing: 11) {
        Image(systemName: fast ? "bolt.fill" : "waveform.path").font(.system(size: 19)).frame(
          width: 27
        ).foregroundStyle(selected ? mint : .white)
        VStack(alignment: .leading, spacing: 3) {
          Text(title).font(.system(size: 15, weight: .semibold))
          Text(subtitle).foregroundStyle(.white.opacity(0.75)).font(.system(size: 12))
        }
        Spacer()
        Image(systemName: selected ? "checkmark.circle.fill" : "circle").font(.system(size: 18))
          .foregroundStyle(selected ? mint : .white.opacity(0.55))
      }.padding(.horizontal, 18).frame(height: 65).contentShape(Capsule())
    }.buttonStyle(.plain).glassEffect(
      .regular.tint(selected ? mint.opacity(0.18) : .clear).interactive(), in: .capsule
    )
    .accessibilityAddTraits(selected ? .isSelected : [])
  }
  var options: some View {
    VStack(spacing: 19) {
      GlassEffectContainer(spacing: 9) {
        HStack(spacing: 14) {
          model(false, "High quality", "InstV7n")
          model(true, "Fast", "ZFTurbo")
        }
      }
      HStack(spacing: 13) {
        Button(action: s.folder) {
          Label(
            s.destination.path.replacingOccurrences(
              of: fm.homeDirectoryForCurrentUser.path, with: "~"), systemImage: "folder"
          )
          .font(.system(size: 13, weight: .medium)).lineLimit(1).truncationMode(.middle).padding(
            .horizontal, 5
          ).frame(height: 26)
        }.buttonStyle(.glass).controlSize(.large).help("Change output folder").accessibilityLabel(
          "Change output folder, " + s.destination.path)
        Spacer()
        Button(action: s.launch) {
          Label("Separate tracks", systemImage: "waveform").font(
            .system(size: 15, weight: .semibold)
          ).padding(.horizontal, 15).frame(height: 30)
        }.controlSize(.large).buttonStyle(.glassProminent).tint(mint).foregroundStyle(
          s.source == nil ? Color.white : Color.black
        )
        .disabled(s.source == nil).keyboardShortcut(.return, modifiers: []).fixedSize()
      }
    }
  }
  var progress: some View {
    VStack(spacing: 19) {
      HStack {
        Text(s.stopping ? "Stopping…" : s.preparing.isEmpty ? s.stage : s.preparing).font(
          .system(size: 16, weight: .medium))
        Spacer()
        if !s.preparing.isEmpty {
          ProgressView().controlSize(.small)
        } else {
          Text("\(s.percent)%").monospacedDigit()
        }
      }
      if s.preparing.isEmpty { ProgressView(value: Double(s.percent), total: 100).tint(mint) }
      Button("Cancel", action: s.cancel).disabled(s.stopping).buttonStyle(.glass).controlSize(
        .large
      ).keyboardShortcut(.cancelAction)
    }.padding(25).glassEffect(.regular, in: .rect(cornerRadius: 30))
  }
  func stem(_ index: Int, _ name: String, _ color: Color) -> some View {
    let file = name + ".wav"
    let on = s.playing == file && !s.paused
    return HStack(spacing: 15) {
      Button {
        s.play(file)
      } label: {
        Image(systemName: on ? "pause.fill" : "play.fill").font(.system(size: 17)).foregroundStyle(
          color
        ).frame(width: 44, height: 44).contentShape(Circle())
      }.buttonStyle(.plain).glassEffect(
        .regular.tint(color.opacity(0.16)).interactive(), in: .circle
      )
      .accessibilityLabel((on ? "Pause " : "Play ") + name)
      VStack(alignment: .leading, spacing: 8) {
        Text(name).font(.system(size: 16, weight: .semibold))
        Peaks(
          peaks: s.peaks[index], color: color,
          played: s.position / max(0.001, s.player?.duration ?? 1)
        ).frame(height: 45)
      }
      Button {
        if let u = s.result {
          NSWorkspace.shared.activateFileViewerSelecting([u.appendingPathComponent(file)])
        }
      } label: {
        Image(systemName: "folder").font(.system(size: 15)).frame(width: 23, height: 25)
      }.buttonStyle(.glass).help("Show " + file + " in Finder").accessibilityLabel(
        "Show " + file + " in Finder")
    }.padding(.vertical, 5)
  }
  func results(_ output: URL) -> some View {
    VStack(spacing: 20) {
      VStack(spacing: 8) {
        Text("Tracks saved").font(.system(size: 30, weight: .semibold, design: .rounded))
        Text(s.source?.lastPathComponent ?? "").lineLimit(1).truncationMode(.middle)
          .foregroundStyle(.white.opacity(0.78))
      }.padding(.bottom, 10)
      stem(0, "Instrumental", mint)
      stem(1, "Vocals", violet)
      if let player = s.player {
        HStack {
          Text(clockText(s.position))
          Slider(
            value: Binding(
              get: { s.position },
              set: { v in
                s.position = v
                player.currentTime = v
              }), in: 0...max(0.01, player.duration)
          ).tint(mint).accessibilityLabel("Playback position")
          Text(clockText(player.duration))
        }.font(.system(size: 12, design: .monospaced)).frame(height: 24)
      } else {
        Text("Switch tracks while listening to compare the same moment.").foregroundStyle(muted)
          .frame(height: 24)
      }
      HStack(spacing: 12) {
        Button("New song", action: s.choose).buttonStyle(.glass)
        Button("Separate again") {
          s.stopAudio()
          s.result = nil
          s.error = ""
        }.buttonStyle(.glass)
        Spacer()
        Button {
          NSWorkspace.shared.open(output)
        } label: {
          Label("Open folder", systemImage: "folder.fill").padding(.horizontal, 8)
        }
        .buttonStyle(.glassProminent).tint(mint).foregroundStyle(.black)
      }.controlSize(.large)
    }
  }
  var body: some View {
    VStack(spacing: 0) {
      header
      Spacer(minLength: 8)
      if let output = s.result {
        results(output)
        Spacer(minLength: 10)
      } else {
        input
        Spacer(minLength: 14)
        if s.busy { progress } else { options }
      }
      Group {
        if !s.error.isEmpty {
          Text(s.error).foregroundStyle(Color(red: 1, green: 0.72, blue: 0.62)).fixedSize(
            horizontal: false, vertical: true)
        } else if s.needsSetup && !s.busy && s.result == nil {
          Text("First use downloads the engine and selected model. Audio stays on your Mac.")
        } else {
          Text("Stereo WAV     ·     24-bit     ·     44.1 kHz").tracking(0.3)
        }
      }.font(.system(size: 12, weight: .medium)).foregroundStyle(muted).multilineTextAlignment(
        .center
      ).frame(height: 34).padding(.top, 10)
    }.padding(.horizontal, 39).padding(.top, 10).padding(.bottom, 13)
      .frame(width: 700, height: 563)
      .background(Artwork().allowsHitTesting(false))
      .overlay { if s.over { RoundedRectangle(cornerRadius: 22).stroke(mint, lineWidth: 3) } }
      .onDrop(of: [UTType.fileURL], isTargeted: $s.over) { items in
        guard let item = items.first, !s.busy else { return false }
        _ = item.loadObject(ofClass: URL.self) { url, _ in
          if let u = url { DispatchQueue.main.async { s.use(u) } }
        }
        return true
      }.environment(\.colorScheme, .dark)
  }
}
