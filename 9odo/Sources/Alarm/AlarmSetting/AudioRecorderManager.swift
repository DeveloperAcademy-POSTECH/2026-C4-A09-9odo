//
//  AudioRecorderManager.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//

import AVFoundation
import Speech
import Observation
import Foundation
import FoundationModels

struct BGMTrack: Identifiable, Equatable, Hashable {
    let id: Int
    let name: String
    let fileName: String

    static let allTracks: [BGMTrack] = [
        BGMTrack(id: 0, name: "웅장한 브금",    fileName: "bgm0_15s"),
        BGMTrack(id: 1, name: "간지나는 브금",  fileName: "bgm1_15s"),
        BGMTrack(id: 2, name: "신나는 브금",    fileName: "bgm2_15s"),
        BGMTrack(id: 3, name: "차분한 브금",    fileName: "bgm3_15s"),
        BGMTrack(id: 4, name: "고요한 브금",    fileName: "bgm4_15s"),
        BGMTrack(id: 5, name: "파워풀한 브금",  fileName: "bgm5_15s"),
        BGMTrack(id: 6, name: "몽환적인 브금",  fileName: "bgm6_15s"),
        BGMTrack(id: 7, name: "영화 같은 브금", fileName: "bgm7_15s"),
        BGMTrack(id: 8, name: "트렌디한 브금",  fileName: "bgm8_15s"),
    ]
}

@Observable
class AudioRecorderManager: NSObject, AVAudioPlayerDelegate {
    var isRecording: Bool = false
    var hasRecorded: Bool = false
    var isAuthorized: Bool = false
    var isMixing: Bool = false
    var isPlaying: Bool = false
    var selectedBGM: BGMTrack = BGMTrack.allTracks[0]
    var previewingBGM: BGMTrack? = nil

    /// 실시간 STT 텍스트 (녹음 중 업데이트)
    var recognizedText: String = ""
    /// 파형 시각화용 레벨 샘플 (0.0 ~ 1.0, 최대 50개)
    var audioLevels: [Float] = []
    /// Foundation Models로 요약한 다짐 한 줄 (믹싱 완료 후 비동기 생성)
    var sttSummary: String = ""
    var isSummarizing: Bool = false

    // STT 누적 (SFSpeechRecognizer가 앞 텍스트를 잘라낼 때 대비)
    private var sttAccumulatedPrefix: String = ""
    private var sttLastText: String = ""

    // 믹싱 완료 후 임시 저장되는 파일명
    let soundFileName = "mission_record_temp.m4a"
    // 녹음 임시 파일명 (CAF: AVAudioEngine 네이티브 포맷)
    private let tempVoiceFileName = "voice_temp.caf"
    private let maxRecordingDuration: TimeInterval = 15
    private var autoStopTimer: Timer?
    private var audioPlayer: AVAudioPlayer?
    private let mixer = AudioMixerManager()

    // AVAudioEngine (녹음 + STT + 파형 동시 처리)
    private let audioEngine = AVAudioEngine()
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "ko-KR"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var recordingFile: AVAudioFile?

    override init() {
        super.init()
        checkMicrophonePermission()
        SFSpeechRecognizer.requestAuthorization { _ in }
    }

    func checkMicrophonePermission() {
        AVAudioApplication.requestRecordPermission { allowed in
            DispatchQueue.main.async { self.isAuthorized = allowed }
        }
    }

    func toggleRecording() {
        if isRecording { stopRecording() } else { startRecording() }
    }

    // MARK: - 녹음 시작 (Engine 기반)

    private func startRecording() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            print("세션 설정 실패: \(error)"); return
        }

        // 임시 파일 경로
        let soundsURL = FileManager.default
            .urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Sounds")
        try? FileManager.default.createDirectory(at: soundsURL, withIntermediateDirectories: true)
        let voiceURL = soundsURL.appendingPathComponent(tempVoiceFileName)
        try? FileManager.default.removeItem(at: voiceURL)

        // STT 요청 준비
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        recognitionRequest?.shouldReportPartialResults = true

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        // 파일 생성 (Engine 네이티브 포맷으로 저장 → CAF)
        do {
            recordingFile = try AVAudioFile(forWriting: voiceURL, settings: format.settings)
        } catch {
            print("녹음 파일 생성 실패: \(error)"); return
        }

        // 탭 설치: 파일 쓰기 + STT 피드 + 파형 샘플링
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let self else { return }
            try? self.recordingFile?.write(from: buffer)
            self.recognitionRequest?.append(buffer)
            self.sampleLevel(buffer: buffer)
        }

        do {
            audioEngine.prepare()
            try audioEngine.start()
        } catch {
            print("Engine 시작 실패: \(error)")
            inputNode.removeTap(onBus: 0)
            return
        }

        // STT 태스크 시작
        if let recognizer = speechRecognizer, recognizer.isAvailable,
           let request = recognitionRequest {
            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                guard let self else { return }
                if let result = result {
                    DispatchQueue.main.async {
                        let current = result.bestTranscription.formattedString
            // STT가 앞 텍스트를 잘라내는 경우 감지 → 이전 텍스트 누적 저장
            if current.count < self.sttLastText.count && !self.sttLastText.isEmpty {
                self.sttAccumulatedPrefix += (self.sttAccumulatedPrefix.isEmpty ? "" : " ") + self.sttLastText
            }
            self.sttLastText = current
            let full = self.sttAccumulatedPrefix.isEmpty ? current : self.sttAccumulatedPrefix + " " + current
            self.recognizedText = full
                    }
                }
            }
        }

        DispatchQueue.main.async {
            self.isRecording = true
            self.hasRecorded = false
            self.recognizedText = ""
            self.audioLevels = []
            self.sttAccumulatedPrefix = ""
            self.sttLastText = ""
            // 최대 녹음 시간 후 자동 정지
            self.autoStopTimer = Timer.scheduledTimer(
                withTimeInterval: self.maxRecordingDuration,
                repeats: false
            ) { [weak self] _ in self?.stopRecording() }
        }
        print("녹음 시작됨 (Engine): \(voiceURL.path)")
    }

    // MARK: - 파형 레벨 샘플링

    private func sampleLevel(buffer: AVAudioPCMBuffer) {
        guard let data = buffer.floatChannelData?[0] else { return }
        let frameCount = Int(buffer.frameLength)
        guard frameCount > 0 else { return }
        var sum: Float = 0
        for i in 0..<frameCount { sum += data[i] * data[i] }
        let rms = sqrt(sum / Float(frameCount))
        let normalized = min(1.0, rms * 20) // 증폭해서 시각화
        DispatchQueue.main.async {
            self.audioLevels.append(normalized)
            if self.audioLevels.count > 50 { self.audioLevels.removeFirst() }
        }
    }

    // MARK: - 녹음 종료 → 믹싱

    private func stopRecording() {
        autoStopTimer?.invalidate()
        autoStopTimer = nil

        // STT 종료
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil

        // Engine 종료
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recordingFile = nil

        DispatchQueue.main.async {
            self.isRecording = false
            self.isMixing = true
        }

        // BGM 믹싱 (백그라운드)
        Task.detached(priority: .userInitiated) { [self] in
            do {
                let fileManager = FileManager.default
                let libraryURL = fileManager.urls(for: .libraryDirectory, in: .userDomainMask)[0]
                let soundsURL = libraryURL.appendingPathComponent("Sounds")
                let voiceURL = soundsURL.appendingPathComponent(self.tempVoiceFileName)
                let outputURL = soundsURL.appendingPathComponent(self.soundFileName)

                try await self.mixer.mix(
                    voiceURL: voiceURL,
                    outputURL: outputURL,
                    bgmFileName: self.selectedBGM.fileName
                )
                print("믹싱 완료: \(outputURL.path)")
            } catch {
                print("믹싱 실패: \(error)")
            }
            await MainActor.run {
                self.isMixing = false
                self.hasRecorded = true
            }

            // Foundation Models로 다짐 요약 (백그라운드)
            let textToSummarize = await MainActor.run { self.recognizedText }
            if !textToSummarize.isEmpty {
                await MainActor.run { self.isSummarizing = true }
                let summary = await self.summarizeWithFoundationModel(textToSummarize)
                await MainActor.run {
                    self.sttSummary = summary
                    self.isSummarizing = false
                }
            }
        }

        // 오디오 세션 복구
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: - BGM 미리듣기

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

    // MARK: - 녹음 재생

    func togglePlayback() {
        if isPlaying {
            audioPlayer?.stop()
            isPlaying = false
        } else {
            let outputURL = FileManager.default
                .urls(for: .libraryDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("Sounds/\(soundFileName)")
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .default)
                try session.setActive(true)
                audioPlayer = try AVAudioPlayer(contentsOf: outputURL)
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
        recognizedText = ""
        audioLevels = []
        sttSummary = ""
        isSummarizing = false
    }

    // MARK: - Foundation Models 요약

    private func summarizeWithFoundationModel(_ text: String) async -> String {
        guard !text.isEmpty else { return "" }
        do {
            let session = LanguageModelSession()
            let prompt = """
            다음은 사용자가 말한 다짐이야. 핵심만 담아 짧게 한 문장으로 정리해줘. \
            반드시 한국어로, 존댓말 없이, 문장 끝에 마침표 없이:
            \(text)
            """
            let response = try await session.respond(to: prompt)
            return response.content
        } catch {
            print("Foundation Models 요약 실패: \(error)")
            return ""
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async {
            self.isPlaying = false
            self.previewingBGM = nil
        }
    }
}
