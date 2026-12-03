import Foundation
import AVFoundation

let bundle = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let names = ["drop", "bell", "morning", "spark", "breeze", "pearl", "wood", "piano", "sun", "cloud", "chime", "wink"]
for name in names {
    let url = bundle.appendingPathComponent(name + ".wav")
    let audio = try AVAudioFile(forReading: url)
    precondition(audio.length > 0 && Double(audio.length) / audio.processingFormat.sampleRate < 3, name)
    let buffer = AVAudioPCMBuffer(pcmFormat: audio.processingFormat, frameCapacity: AVAudioFrameCount(audio.length))!
    try audio.read(into: buffer)
    precondition(buffer.frameLength > 0, name)
    guard let samples = buffer.floatChannelData?[0] else { fatalError("Cannot decode " + name) }
    var peak: Float = 0
    for i in 0..<Int(buffer.frameLength) { peak = max(peak, abs(samples[i])) }
    precondition(peak > 0.03, "Silent audio " + name)
    print("Decoded " + name + " peak=" + String(peak))
}
print("All 12 packaged custom sounds decoded by Apple AVFoundation; audible playback requires iPhone test.")
