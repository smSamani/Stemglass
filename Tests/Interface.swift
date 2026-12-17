import AVFoundation
import AppKit

extension Delegate {
  #if QA
    var qa: URL { URL(fileURLWithPath: ProcessInfo.processInfo.environment["QA"]!) }
    func shot(_ key: String) {
      let view = window.contentView!
      let rect = view.bounds
      print(key, rect, s.error, s.result?.path ?? "")
      fflush(stdout)
    }
    func check() {
      shot("empty")
      s.destination = qa.appendingPathComponent("trial")
      s.use(qa.appendingPathComponent("Mix.wav"))
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
        self.shot("ready")
        self.s.launch()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) {
          self.shot("running")
          self.checkResult()
        }
      }
    }
    func checkResult() {
      if s.busy {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.checkResult() }
        return
      }
      shot("done")
      guard let d = s.result else { exit(3) }
      for file in ["Vocals.wav", "Instrumental.wav"] {
        let audio = try! AVAudioPlayer(contentsOf: d.appendingPathComponent(file))
        precondition(audio.duration > 0 && audio.prepareToPlay())
      }
      s.play("Vocals.wav")
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
        self.s.play("Vocals.wav")
        precondition(self.s.paused)
        let offset = self.s.position
        self.s.play("Instrumental.wav")
        precondition(self.s.playing == "Instrumental.wav" && abs(self.s.position - offset) < 0.2)
        self.shot("play")
        self.afterPlay()
      }
    }
    func afterPlay() {
      s.stopAudio()
      s.result = nil
      s.fast = true
      s.launch()
      DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
        self.s.cancel()
        self.checkCancel()
      }
    }
    func checkCancel() {
      if s.busy {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.checkCancel() }
        return
      }
      precondition(s.result == nil && s.job == nil && s.error.isEmpty)
      s.use(qa.appendingPathComponent("bad.mp3"))
      s.launch()
      DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self.checkInvalid() }
    }
    func checkInvalid() {
      if s.busy {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.checkInvalid() }
        return
      }
      precondition(!s.error.isEmpty && s.result == nil)
      shot("invalid")
      NSApp.terminate(nil)
    }

  #endif
}
