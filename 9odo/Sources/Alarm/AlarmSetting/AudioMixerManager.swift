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

    // Task.detached에서 백그라운드 호출되면 일로옴
    func mix(voiceURL: URL, outputURL: URL, bgmFileName: String, maxDuration: Double = 15.0) async throws {
        // 여기서 유저가 선택한 BGM 파일 가져옴
        guard let bgmURL = Bundle.main.url(forResource: bgmFileName, withExtension: "mp3") else {
            throw MixError.bgmNotFound
        }

        let bgmAsset = AVURLAsset(url: bgmURL) //얘가 bgm 파일이고 : 15초짜리 파일을 가져오고
        let voiceAsset = AVURLAsset(url: voiceURL) // 얘가 목소리 파일 : 녹음한 목소리 반복해서 15초 맞춤

        let composition = AVMutableComposition()
        guard let bgmTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid),
              let voiceTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else {
            throw MixError.trackLoadFailed
        }

        // BGM : 15초
        let bgmDuration = try await bgmAsset.load(.duration)
        let limitedBGMDuration = CMTimeMinimum(bgmDuration, CMTime(seconds: maxDuration, preferredTimescale: 600))
        let bgmSources = try await bgmAsset.loadTracks(withMediaType: .audio)
        guard let bgmSource = bgmSources.first else { throw MixError.trackLoadFailed }
        try bgmTrack.insertTimeRange(CMTimeRange(start: .zero, duration: limitedBGMDuration), of: bgmSource, at: .zero)

        // Voice: 반복해서 15초 맞춤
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

        try? FileManager.default.removeItem(at: outputURL)

        // AVAssetExportSession을 하면 하드웨어 가속을 사용함. 원래 믹싱이 오래걸렸는데 개빨라짐
        guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetAppleM4A) else {
            throw MixError.exportFailed
        }

        try await exporter.export(to: outputURL, as: .m4a)
    }
}
