//
//  AudioRecorderManager.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//


import AVFoundation
import Observation
import Foundation

@Observable
class AudioRecorderManager: NSObject, AVAudioRecorderDelegate {
    var isRecording: Bool = false
    var hasRecorded: Bool = false
    var isAuthorized: Bool = false
    
    // 알람 사운드로 쓸 파일명 고정
    let soundFileName = "mission_record.wav"
    private var audioRecorder: AVAudioRecorder?
    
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
            
            // 파일 경로 지정
            let fileUrl = soundsUrl.appendingPathComponent(soundFileName)
            
            // 녹음 품질 설정 (.wav 형식에 맞는 PCM 세팅)
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatLinearPCM),
                AVSampleRateKey: 44100.0,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]
            
            audioRecorder = try AVAudioRecorder(url: fileUrl, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.record()
            
            DispatchQueue.main.async {
                self.isRecording = true
                self.hasRecorded = false
            }
            print("🎙️ 녹음 시작됨: \(fileUrl.path)")
            
        } catch {
            print("❌ 녹음 시작 실패: \(error)")
        }
    }
    
    private func stopRecording() {
        audioRecorder?.stop()
        DispatchQueue.main.async {
            self.isRecording = false
            self.hasRecorded = true
        }
        print("🛑 녹음 완료!")
    }
}
