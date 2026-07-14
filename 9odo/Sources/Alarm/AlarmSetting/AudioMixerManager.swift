//
//  AudioMixerManager.swift
//  9odo
//

import AVFoundation
import Foundation

class AudioMixerManager {
    enum MixError: Error {
        case bgmNotFound
        case trackLoadFailed
        case exportFailed
    }

    /// 목소리 + BGM을 합성해서 outputURL에 저장 (AVAssetExportSession 하드웨어 가속)
    /// BGM은 maxDuration(초)까지만, 목소리는 앞에 한 번만 오버레이
    func mix(voiceURL: URL, outputURL: URL, bgmFileName: String, maxDuration: Double = 15.0) async throws {
        guard let bgmURL = Bundle.main.url(forResource: bgmFileName, withExtension: "mp3") else {
            throw MixError.bgmNotFound
        }

        let bgmAsset = AVURLAsset(url: bgmURL)
        let voiceAsset = AVURLAsset(url: voiceURL)

        let composition = AVMutableComposition()
        guard let bgmTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid),
              let voiceTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else {
            throw MixError.trackLoadFailed
        }

        // BGM: maxDuration 초까지만 삽입
        let bgmDuration = try await bgmAsset.load(.duration)
        let limitedBGMDuration = CMTimeMinimum(bgmDuration, CMTime(seconds: maxDuration, preferredTimescale: 600))
        let bgmSources = try await bgmAsset.loadTracks(withMediaType: .audio)
        guard let bgmSource = bgmSources.first else { throw MixError.trackLoadFailed }
        try bgmTrack.insertTimeRange(CMTimeRange(start: .zero, duration: limitedBGMDuration), of: bgmSource, at: .zero)

        // Voice: BGM 끝날 때까지 반복 삽입
        let voiceDuration = try await voiceAsset.load(.duration)
        let voiceSources = try await voiceAsset.loadTracks(withMediaType: .audio)
        guard let voiceSource = voiceSources.first else { throw MixError.trackLoadFailed }

        var currentTime = CMTime.zero
        while currentTime < limitedBGMDuration {
            let remaining = CMTimeSubtract(limitedBGMDuration, currentTime)
            let insertDuration = CMTimeMinimum(voiceDuration, remaining)
            try voiceTrack.insertTimeRange(CMTimeRange(start: .zero, duration: insertDuration), of: voiceSource, at: currentTime)
            currentTime = CMTimeAdd(currentTime, voiceDuration)
        }

        // 기존 파일 삭제 후 export
        try? FileManager.default.removeItem(at: outputURL)

        guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetAppleM4A) else {
            throw MixError.exportFailed
        }
        exporter.outputURL = outputURL
        exporter.outputFileType = .m4a

        await exporter.export()

        if let error = exporter.error { throw error }
    }
}
