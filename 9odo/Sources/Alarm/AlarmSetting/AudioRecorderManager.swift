//
//  AudioRecorderManager.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//


import AVFoundation
import Observation
import Foundation

struct BGMTrack: Identifiable, Equatable, Hashable {
    let id: Int
    let name: String
    let fileName: String

    static let allTracks: [BGMTrack] = (0...8).map {
        BGMTrack(id: $0, name: "BGM \($0 + 1)", fileName: "bgm\($0)_15s")
    }
}

@Observable
class AudioRecorderManager: NSObject, AVAudioRecorderDelegate, AVAudioPlayerDelegate {
    var isRecording: Bool = false
    var hasRecorded: Bool = false
    var isAuthorized: Bool = false
    var isMixing: Bool = false
    var isPlaying: Bool = false
    var selectedBGM: BGMTrack = BGMTrack.allTracks[0]
    var previewingBGM: BGMTrack? = nil

    // 믹싱 완료 후 임시 저장되는 파일명 (알람 예약 시 alarmID 기반으로 rename됨)
    let soundFileName = "mission_record_temp.m4a"
    // 녹음 임시 파일명 (믹싱 전 목소리만 저장)
    private let tempVoiceFileName = "voice_temp.wav"
    // 최대 녹음 시간 (초)
    private let maxRecordingDuration: TimeInterval = 15
    private var autoStopTimer: Timer?
    private var audioRecorder: AVAudioRecorder?
    private var audioPlayer: AVAudioPlayer?
    private let mixer = AudioMixerManager()
    
    override init() {
        super.init()
        checkMicrophonePermission()
    }
    
    func checkMicrophonePermission() {
        AVAudioApplication.requestRecordPermission { allowed in
            DispatchQueue.main.async {
                self.isAuthorized = allowed
            }
        }
    }
    
    func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }
    
    // 녹음 시작하는 함수
    private func startRecording() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default)
            try session.setActive(true)
            
            // AlarmKit이 인식할 수 있는 시스템 폴더(Library/Sounds) 경로 생성
            let fileManager = FileManager.default
            let libraryUrl = fileManager.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            let soundsUrl = libraryUrl.appendingPathComponent("Sounds")
            
            if !fileManager.fileExists(atPath: soundsUrl.path) {
                try fileManager.createDirectory(at: soundsUrl, withIntermediateDirectories: true, attributes: nil)
            }
            
            // 녹음은 임시 파일에 저장 (믹싱 후 최종 파일로 교체)
            let fileUrl = soundsUrl.appendingPathComponent(tempVoiceFileName)
            
            // 녹음 품질 설정 (.wav 형식에 맞는 PCM 세팅)
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatLinearPCM),
                AVSampleRateKey: 44100.0,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]
            
            audioRecorder = try AVAudioRecorder(url: fileUrl, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.record(forDuration: maxRecordingDuration)

            DispatchQueue.main.async {
                self.isRecording = true
                self.hasRecorded = false
                // 15초 후 자동 정지
                self.autoStopTimer = Timer.scheduledTimer(withTimeInterval: self.maxRecordingDuration, repeats: false) { [weak self] _ in
                    self?.stopRecording()
                }
            }
            print("녹음 시작됨: \(fileUrl.path)")
            
        } catch {
            print("녹음 시작 실패: \(error)")
        }
    }
    
    func toggleBGMPreview(_ bgm: BGMTrack) {
        if previewingBGM == bgm {
            audioPlayer?.stop()
            previewingBGM = nil
        } else {
            guard let url = Bundle.main.url(forResource: bgm.fileName, withExtension: "mp3") else { return }
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .default)
                try session.setActive(true)
                audioPlayer = try AVAudioPlayer(contentsOf: url)
                audioPlayer?.delegate = self
                audioPlayer?.play()
                previewingBGM = bgm
            } catch {
                print("BGM 미리듣기 실패: \(error)")
            }
        }
    }

    func selectBGM(_ bgm: BGMTrack) {
        audioPlayer?.stop()
        previewingBGM = nil
        selectedBGM = bgm
    }

    func togglePlayback() {
        if isPlaying {
            audioPlayer?.stop()
            isPlaying = false
        } else {
            let fileManager = FileManager.default
            let libraryUrl = fileManager.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            let outputUrl = libraryUrl.appendingPathComponent("Sounds/\(soundFileName)")

            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .default)
                try session.setActive(true)

                audioPlayer = try AVAudioPlayer(contentsOf: outputUrl)
                audioPlayer?.delegate = self
                audioPlayer?.play()
                isPlaying = true
            } catch {
                print("재생 실패: \(error)")
            }
        }
    }

    func resetRecording() {
        audioPlayer?.stop()
        isPlaying = false
        hasRecorded = false
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            self.isPlaying = false
            self.previewingBGM = nil
        }
    }

    // 녹음을 종료하고 Library/Sounds/voice_temp.wav 에 PCM(무압축) WAV로 저장
    private func stopRecording() {
        autoStopTimer?.invalidate()
        autoStopTimer = nil
        audioRecorder?.stop() // 녹음 중단 → voice_temp.wav 저장
        DispatchQueue.main.async {
            self.isRecording = false
            self.isMixing = true
        }

        //백그라운드에서 mixer.mixed() 호출 
        Task.detached(priority: .userInitiated) { [self] in
            do {
                let fileManager = FileManager.default
                let libraryUrl = fileManager.urls(for: .libraryDirectory, in: .userDomainMask)[0]
                let soundsUrl = libraryUrl.appendingPathComponent("Sounds")
                let voiceUrl = soundsUrl.appendingPathComponent(self.tempVoiceFileName)
                let outputUrl = soundsUrl.appendingPathComponent(self.soundFileName)

                //여기서 outputURL이 파일 저장 경로인데 mix()함수로 넘기고 mix()에서 믹싱하고 이 경로에 저장 
                try await self.mixer.mix(voiceURL: voiceUrl, outputURL: outputUrl, bgmFileName: self.selectedBGM.fileName)
                print("믹싱 완료: \(outputUrl.path)")
            } catch {
                print("믹싱 실패: \(error)")
            }

            await MainActor.run {
                self.isMixing = false
                self.hasRecorded = true
            }
        }
    }
}
