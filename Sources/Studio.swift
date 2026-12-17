import AVFoundation
import AppKit
import SwiftUI
import UniformTypeIdentifiers

let mint = Color(red: 0.51, green: 0.94, blue: 0.83)
let violet = Color(red: 0.78, green: 0.69, blue: 1)
let muted = Color(red: 0.72, green: 0.72, blue: 0.8)
let fm = FileManager.default
let audioTypes: [UTType] =
  [.audio]
  + ["flac", "ogg", "opus", "wma", "mka", "webm", "mp4"].compactMap {
    UTType(filenameExtension: $0)
  }
func clockText(_ seconds: Double) -> String {
  String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60)
}

final class Studio: ObservableObject {
  @Published var source: URL?
  @Published var preparing = ""
  @Published var peaks: [[Double]] = [[], []]
  let cache = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
    .appendingPathComponent("Stemglass/1")
  var needsSetup: Bool {
    let model = fast ? "mel-roformer-zfturbo-vocals-v1" : "mel-roformer-instv7n"
    return !fm.fileExists(
      atPath: cache.appendingPathComponent("models/" + model + "/model.safetensors").path)
      || !fm.fileExists(atPath: cache.appendingPathComponent("packages").path)
  }
  @Published var destination = fm.urls(for: .musicDirectory, in: .userDomainMask).first!
    .appendingPathComponent("Stemglass")
  @Published var fast = false
  @Published var over = false
  @Published var result: URL?
  @Published var error = ""
  @Published var busy = false
  @Published var stopping = false
  @Published var percent = 0
  @Published var playing = ""
  @Published var paused = false
  @Published var position = 0.0
  var player: AVAudioPlayer?
  var job: URL?
  var process: Process?
  var timer: Timer?
  var quitting = false
  var stage: String {
    switch percent {
    case 0...3: return "Reading audio"
    case 4...6: return "Loading model"
    case 7...91: return "Separating vocals and music"
    default: return "Exporting WAV files"
    }
  }
  init() {
    timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
      self?.tick()
    }
  }
  func tick() {
    if busy, let j = job {
      let value =
        (try? String(contentsOf: j.appendingPathComponent("setup"), encoding: .utf8)) ?? ""
      if preparing != value { preparing = value }
    }
    if busy, let j = job,
      let s = try? String(contentsOf: j.appendingPathComponent("progress"), encoding: .utf8),
      let p = Int(s), p != percent
    {
      percent = p
    }
    if let a = player, !paused {
      position = a.currentTime
      if !a.isPlaying { stopAudio() }
    }
  }
  func choose() {
    guard !busy else { return }
    let p = NSOpenPanel()
    p.allowedContentTypes = audioTypes
    p.canChooseDirectories = false
    p.allowsMultipleSelection = false
    p.prompt = "Choose Song"
    if p.runModal() == .OK, let url = p.url { use(url) }
  }
  func use(_ url: URL) {
    guard !busy else { return }
    guard url.isFileURL,
      (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
    else {
      error = "Choose a local audio file."
      return
    }
    stopAudio()
    source = url
    result = nil
    error = ""
  }
  func folder() {
    let p = NSOpenPanel()
    p.canChooseDirectories = true
    p.canChooseFiles = false
    p.canCreateDirectories = true
    p.prompt = "Select Folder"
    p.directoryURL = destination
    if p.runModal() == .OK, let url = p.url {
      destination = url
      error = ""
    }
  }
  func stopAudio() {
    player?.stop()
    player = nil
    playing = ""
    position = 0
    paused = false
  }
  func play(_ file: String) {
    if playing == file, let a = player {
      if paused {
        paused = !a.play()
      } else {
        a.pause()
        position = a.currentTime
        paused = true
      }
      return
    }
    let seek = player?.currentTime ?? position
    stopAudio()
    guard let url = result?.appendingPathComponent(file),
      let a = try? AVAudioPlayer(contentsOf: url)
    else {
      error = "This track is unavailable. Check its location in Finder."
      return
    }
    #if QA
      a.volume = 0
    #endif
    a.currentTime = min(seek, a.duration)
    if a.play() {
      player = a
      playing = file
      position = a.currentTime
      error = ""
    } else {
      error = "Playback failed. Open the file in Finder."
    }
  }
  func launch() {
    guard let source = source, !busy, let r = Bundle.main.resourceURL else { return }
    stopAudio()
    error = ""
    percent = 0
    stopping = false
    let j = destination.appendingPathComponent(".Stemglass-" + UUID().uuidString)
    do {
      try fm.createDirectory(at: j, withIntermediateDirectories: true)
      job = j
      let proc = Process()
      proc.executableURL = URL(fileURLWithPath: "/bin/bash")
      proc.arguments = [
        r.appendingPathComponent("start.sh").path, source.path, j.path, fast ? "fast" : "studio",
        cache.path,
      ]
      proc.currentDirectoryURL = j
      proc.standardInput = FileHandle.nullDevice
      proc.standardOutput = FileHandle.nullDevice
      proc.standardError = FileHandle.nullDevice
      proc.terminationHandler = { [weak self] p in
        DispatchQueue.main.async { self?.finish(p.terminationStatus) }
      }
      process = proc
      busy = true
      try proc.run()
    } catch {
      self.error =
        job == nil
        ? "Choose a writable output folder."
        : "Could not start the audio engine. Reinstall Stemglass."
      clearJob()
    }
  }
  func cancel() {
    guard busy else { return }
    stopping = true
    if let p = process, p.isRunning {
      let pid = p.processIdentifier
      if getpgid(pid) == pid { kill(-pid, SIGTERM) } else { p.terminate() }
    }
  }
  func clearJob() {
    if let j = job { try? fm.removeItem(at: j) }
    preparing = ""
    job = nil
    process = nil
    busy = false
    stopping = false
  }
  func finish(_ code: Int32) {
    guard let j = job, let source = source else { return }
    defer {
      clearJob()
      if quitting { NSApp.reply(toApplicationShouldTerminate: true) }
    }
    if stopping { return }
    guard code == 0 else {
      let reason = try? String(contentsOf: j.appendingPathComponent("error"), encoding: .utf8)
      switch reason {
      case "decode", "file": error = "Cannot read this file. Choose an unprotected audio file."
      case "space": error = "Free up disk space or choose another output folder."
      case "long": error = "This track exceeds the WAV size limit. Split it into shorter clips."
      case "runtime", "python", "download":
        error = "Setup failed. Check your internet connection and disk space, then retry."
      case "model": error = "The model file is missing. Try again."
      default: error = "Separation failed. Check free space or try the other model."
      }
      return
    }
    var name = source.deletingPathExtension().lastPathComponent
    if name.hasPrefix(".") { name = "Audio " + name }
    while name.utf8.count > 180 { name.removeLast() }
    name += " — Stemglass"
    var target = destination.appendingPathComponent(name)
    var count = 1
    while fm.fileExists(atPath: target.path) {
      count += 1
      target = destination.appendingPathComponent(name + " (\(count))")
    }
    do {
      try fm.moveItem(at: j.appendingPathComponent("audio"), to: target)
      if let data = try? Data(contentsOf: j.appendingPathComponent("peaks")),
        let values = try? JSONDecoder().decode([[Double]].self, from: data), values.count == 2
      {
        peaks = values
      }
      result = target
    } catch { self.error = "Unable to save the tracks. Choose another output folder." }
  }
}
