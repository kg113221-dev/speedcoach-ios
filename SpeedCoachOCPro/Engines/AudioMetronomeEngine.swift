import Foundation
import AVFoundation

final class AudioMetronomeEngine {
    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let sampleRate: Double = 44_100
    private var format: AVAudioFormat!
    private var isEngineConfigured = false
    private var bufferCache: [String: AVAudioPCMBuffer] = [:]

    private let timerQueue = DispatchQueue(label: "com.speedcoach.ocpro.metronome", qos: .userInteractive)
    private var metronomeTimer: DispatchSourceTimer?
    private var isMetronomeRunning = false
    private var currentBpm: Int = 45

    var onMetronomeBeat: (() -> Void)?

    init() {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
    }

    deinit {
        stopMetronome()
        engine.stop()
    }

    func prepareAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Non-fatal in simulator or interrupted audio state
        }

        if !isEngineConfigured {
            engine.attach(playerNode)
            engine.connect(playerNode, to: engine.mainMixerNode, format: format)
            isEngineConfigured = true
        }

        if !engine.isRunning {
            do {
                try engine.start()
            } catch {
                // Will retry on next beep
            }
        }

        if !playerNode.isPlaying {
            playerNode.play()
        }
    }

    func playBeep(frequency: Double = 880, duration: Double = 0.06, gain: Float = 0.25) {
        prepareAudioSession()
        guard engine.isRunning else { return }

        let key = "\(Int(frequency))_\(Int(duration * 1000))_\(Int(gain * 100))"
        let buffer: AVAudioPCMBuffer
        if let cached = bufferCache[key] {
            buffer = cached
        } else if let created = makeSineBuffer(frequency: frequency, duration: duration, gain: gain) {
            bufferCache[key] = created
            buffer = created
        } else {
            return
        }

        playerNode.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !playerNode.isPlaying {
            playerNode.play()
        }
    }

    func startMetronome(bpm: Int) {
        currentBpm = max(20, min(120, bpm))
        isMetronomeRunning = true
        prepareAudioSession()
        restartTimer()
    }

    func updateMetronome(bpm: Int) {
        currentBpm = max(20, min(120, bpm))
        if isMetronomeRunning {
            restartTimer()
        }
    }

    func stopMetronome() {
        isMetronomeRunning = false
        metronomeTimer?.cancel()
        metronomeTimer = nil
    }

    private func restartTimer() {
        metronomeTimer?.cancel()
        metronomeTimer = nil

        let interval = 60.0 / Double(currentBpm)
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: timerQueue)
        timer.schedule(deadline: .now(), repeating: interval, leeway: .milliseconds(2))
        timer.setEventHandler { [weak self] in
            guard let self, self.isMetronomeRunning else { return }
            self.playBeep(frequency: 920, duration: 0.055, gain: 0.28)
            DispatchQueue.main.async {
                self.onMetronomeBeat?()
            }
        }
        metronomeTimer = timer
        timer.resume()
    }

    private func makeSineBuffer(frequency: Double, duration: Double, gain: Float) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(max(1, Int(sampleRate * duration)))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channelData = buffer.floatChannelData?[0] else {
            return nil
        }
        buffer.frameLength = frameCount

        let total = Int(frameCount)
        let attackSamples = max(1, Int(sampleRate * 0.002))
        let decayRatio = Double(0.001 / max(Double(gain), 0.002))

        for i in 0..<total {
            let t = Double(i) / sampleRate
            let progress = Double(i) / Double(max(1, total - 1))
            let attack = i < attackSamples ? Double(i) / Double(attackSamples) : 1.0
            let expDecay = pow(decayRatio, progress)
            let sample = sin(2.0 * Double.pi * frequency * t) * Double(gain) * attack * expDecay
            channelData[i] = Float(sample)
        }
        return buffer
    }
}
