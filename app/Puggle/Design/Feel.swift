import AVFoundation
import CoreHaptics
import SwiftUI
import UIKit

/// The app's touch feedback, in one place so it stays consistent and sparing.
/// iOS plays nothing if the person has switched system haptics off.
@MainActor
enum Haptics {
    /// The switch in Settings. On unless the person turns it off.
    static var isOn: Bool { UserDefaults.standard.object(forKey: Setting.haptics) as? Bool ?? true }

    /// Something was saved or finished: a log, a feed, a sticker.
    static func success() { guard isOn else { return }; UINotificationFeedbackGenerator().notificationOccurred(.success) }

    /// The app is asking before going on: "Too soon?".
    static func warning() { guard isOn else { return }; UINotificationFeedbackGenerator().notificationOccurred(.warning) }

    /// A choice changed: a child, a chip, a colour.
    static func selection() { guard isOn else { return }; UISelectionFeedbackGenerator().selectionChanged() }

    /// A light tap for a button that opens or undoes something.
    static func tap() { guard isOn else { return }; UIImpactFeedbackGenerator(style: .light).impactOccurred() }

    private static var engine: CHHapticEngine?

    /// The milestone: three rising ticks while she winds up, then one full beat as she lets go.
    /// The only composed pattern in the app. Falls back to the plain success tap.
    static func celebrate() {
        guard isOn else { return }
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return success() }
        func tick(_ time: TimeInterval, _ intensity: Float, _ sharpness: Float) -> CHHapticEvent {
            CHHapticEvent(eventType: .hapticTransient,
                          parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                                       CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)],
                          relativeTime: time)
        }
        let glow = CHHapticEvent(eventType: .hapticContinuous,
                                 parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.45),
                                              CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)],
                                 relativeTime: 0.30, duration: 0.22)
        let events = [tick(0, 0.3, 0.4), tick(0.10, 0.45, 0.5), tick(0.20, 0.6, 0.6), tick(0.29, 1.0, 0.7), glow]
        do {
            if engine == nil { engine = try CHHapticEngine() }
            try engine?.start()
            let player = try engine?.makePlayer(with: CHHapticPattern(events: events, parameters: []))
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            success()
        }
    }

    /// A soft swell with nothing sharp in it: light passing through a child's mark as it is finished.
    static func swell() {
        guard isOn else { return }
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return tap() }
        let rise = CHHapticParameterCurve(parameterID: .hapticIntensityControl,
                                          controlPoints: [.init(relativeTime: 0, value: 0.1), .init(relativeTime: 0.35, value: 1), .init(relativeTime: 0.9, value: 0)],
                                          relativeTime: 0)
        let hum = CHHapticEvent(eventType: .hapticContinuous,
                                parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                                             CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)],
                                relativeTime: 0, duration: 0.9)
        do {
            if engine == nil { engine = try CHHapticEngine() }
            try engine?.start()
            let player = try engine?.makePlayer(with: CHHapticPattern(events: [hum], parameterCurves: [rise]))
            try player?.start(atTime: CHHapticTimeImmediate)
        } catch {
            tap()
        }
    }

    /// A stamp landing on paper: one heavy hit.
    static func thud() { guard isOn else { return }; UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 1) }

    /// One notch of a stepper.
    static func step() { guard isOn else { return }; UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.6) }
}

/// The app's sounds: few, soft, and none at night (`docs/book-material-rules.md`, rule 12). They are made here
/// from plain tones, so there are no sound files. They play as "ambient" sound: the phone's silent switch
/// silences them and they never stop someone's music.
@MainActor
enum Sounds {
    /// No switch in Settings yet; "sounds" set to false turns them off.
    static var isOn: Bool { UserDefaults.standard.object(forKey: "sounds") as? Bool ?? true }

    /// One struck note: when it starts, its pitch, how loud, and how long it rings.
    /// `rise` is how long it takes to reach full: a struck note is there at once, a held one swells in.
    struct Note { var at: Double; var pitch: Double; var loud: Double; var ring: Double; var rise = 0.012 }

    private static var engine: AVAudioEngine?
    private static var player: AVAudioPlayerNode?
    private static var markTune: AVAudioPCMBuffer?

    /// A child's mark being drawn: a note as the ring closes, two as the petals and the middle close together,
    /// and a soft chord as the light passes through. The times match `MedallionWelcomeMock`.
    static let markNotes: [Note] = [
        Note(at: 1.70, pitch: 587.33, loud: 0.10, ring: 0.9),
        Note(at: 2.60, pitch: 739.99, loud: 0.10, ring: 0.9),
        Note(at: 2.74, pitch: 880.00, loud: 0.10, ring: 0.9),
        Note(at: 3.60, pitch: 293.66, loud: 0.10, ring: 1.5),
        Note(at: 3.62, pitch: 440.00, loud: 0.08, ring: 1.5),
        Note(at: 3.64, pitch: 587.33, loud: 0.07, ring: 1.4),
        Note(at: 3.66, pitch: 739.99, loud: 0.06, ring: 1.3),
        Note(at: 3.70, pitch: 1174.66, loud: 0.035, ring: 1.1),
    ]

    /// A second way for the mark (Tom, 3 December 2026, pointing at the opening of a hopeful orchestral and
    /// electronic track as the feeling to aim for; this is made here and takes nothing from it). A warm held
    /// chord swells in under the drawing, plucked notes climb in step at 124 beats a minute, landing on the
    /// lines closing, and a fuller chord opens with the light. Tom chose this one "for now" (3 December 2026); a recorded
    /// sound may replace it. The first way is kept: "-debugMarkSound bells".
    ///
    /// The ending was written for a glow opening outward. With the shine chosen instead, Tom asked for it to
    /// fit better (3 December 2026): `glint` makes the chord lighter and quicker, and sends a run of small
    /// high notes up with the glint as it crosses, the last one for the thinner glint behind it. The fuller
    /// ending is kept: "-debugMarkSound chord".
    static func markHopeful(glint: Bool) -> [Note] {
        var notes: [Note] = []
        // The held chord, each note twice a hair apart so it is warm rather than pure.
        for (pitch, loud) in [(146.83, 0.055), (220.0, 0.045), (369.99, 0.03)] {
            for lean in [0.997, 1.003] { notes.append(Note(at: 0, pitch: pitch * lean, loud: loud, ring: 3.2, rise: 1.6)) }
        }
        // The plucks: twelve, a half-beat apart, the last a half-beat before the light.
        let climb = [293.66, 440, 587.33, 739.99, 440, 587.33, 739.99, 880, 587.33, 739.99, 880, 1174.66]
        for (index, pitch) in climb.enumerated() {
            notes.append(Note(at: 3.6 - Double(12 - index) * 60 / 124 / 2, pitch: pitch, loud: 0.028 + 0.004 * Double(index), ring: 0.45))
        }
        if glint {
            for (pitch, loud) in [(146.83, 0.04), (220.0, 0.04), (293.66, 0.04), (369.99, 0.035), (440.0, 0.03)] {
                for lean in [0.997, 1.003] { notes.append(Note(at: 3.6, pitch: pitch * lean, loud: loud, ring: 1.3, rise: 0.15)) }
            }
            let run = [880.0, 1174.66, 1479.98, 1760, 2349.32, 2959.96]
            for (index, pitch) in run.enumerated() {
                notes.append(Note(at: 3.72 + Double(index) * 0.11, pitch: pitch, loud: 0.026 - 0.003 * Double(index), ring: 0.7))
            }
            notes.append(Note(at: 4.75, pitch: 1760, loud: 0.012, ring: 0.9))
            return notes
        }
        // The light: the chord again, fuller, with a little shimmer on top.
        for (pitch, loud) in [(146.83, 0.07), (220.0, 0.06), (293.66, 0.05), (369.99, 0.045), (440.0, 0.035)] {
            for lean in [0.997, 1.003] { notes.append(Note(at: 3.6, pitch: pitch * lean, loud: loud, ring: 1.5, rise: 0.25)) }
        }
        for (wait, pitch) in [(0.0, 880.0), (0.06, 1174.66), (0.12, 1479.98)] {
            notes.append(Note(at: 3.6 + wait, pitch: pitch, loud: 0.03, ring: 1.2))
        }
        return notes
    }

    /// The notes as sound: each a soft bell, a pure tone with two quiet overtones that die away sooner.
    static func tune(_ notes: [Note], length: Double) -> AVAudioPCMBuffer? {
        let rate = 44_100.0
        guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(length * rate)),
              let samples = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = buffer.frameCapacity
        let count = Int(buffer.frameLength)
        for index in 0..<count { samples[index] = 0 }
        for note in notes {
            let first = Int(note.at * rate)
            for index in first..<count {
                let t = Double(index - first) / rate
                let fall = exp(-t / note.ring)
                if fall < 0.0005 { break }
                let turn = 2 * Double.pi * note.pitch * t
                let wave = sin(turn) + 0.28 * sin(2 * turn) * exp(-t / (note.ring * 0.5)) + 0.08 * sin(3 * turn) * exp(-t / (note.ring * 0.3))
                samples[index] += Float(wave * min(1, t / note.rise) * fall * note.loud)
            }
        }
        // The very end is faded, so it cannot click.
        let tail = Int(0.05 * rate)
        for index in max(0, count - tail)..<count { samples[index] *= Float(count - index) / Float(tail) }
        return buffer
    }

    static func mark() {
        if markTune == nil {
            let which = UserDefaults.standard.string(forKey: "debugMarkSound")
            markTune = tune(which == "bells" ? markNotes : markHopeful(glint: which != "chord"), length: 7)
        }
        if let markTune { play(markTune) }
    }

    static func stop() { player?.stop() }

    private static func play(_ buffer: AVAudioPCMBuffer) {
        guard isOn, !Palette.isNight else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
            try AVAudioSession.sharedInstance().setActive(true)
            if engine == nil {
                let engine = AVAudioEngine(), player = AVAudioPlayerNode()
                engine.attach(player)
                engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
                self.engine = engine
                self.player = player
            }
            if engine?.isRunning == false { try engine?.start() }
            player?.stop()
            player?.scheduleBuffer(buffer, at: nil, options: .interrupts)
            player?.play()
        } catch {
            // No sound is better than a broken moment.
        }
    }
}

/// A button that gives a little under the finger. With Reduce Motion on it dims instead of moving.
struct PressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var scale: CGFloat = 0.95

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? scale : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(duration: 0.2, bounce: 0), value: configuration.isPressed)
    }
}

extension View {
    /// Liquid Glass for a control that is pressed often: on iOS 26 it lifts and
    /// warps under the finger. Earlier versions keep the flat fill.
    /// Only for controls; content such as cards and rows stays solid.
    @ViewBuilder
    func glassControl<S: Shape>(_ shape: S, fallback: Color, tint: Color? = nil, quiet: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            // "Quiet" is the clear glass: it takes the colour of what is under it, so a
            // row of them does not outshine the content. It still lifts when pressed.
            self.glassEffect((quiet ? Glass.clear : Glass.regular).tint(tint).interactive(), in: shape)
        } else {
            self.background(tint ?? fallback, in: shape)
        }
    }
}
