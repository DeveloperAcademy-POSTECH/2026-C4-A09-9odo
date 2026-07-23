//
//  SpeechRecognizerManager.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//

import Foundation
import Speech
import Observation

@Observable
class SpeechRecognizerManager {
    var recognizedText: String = ""
    var isRecording: Bool = false
    var isAuthorized: Bool = false
    /// 파형 시각화용 레벨 (0.0~1.0, 최대 40개)
    var audioLevels: [Float] = []
    
    // 한국어 인식기 세팅
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "ko-KR"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    
    init() {
        requestAuthorization()
    }
    
    // 1. 권한 요청
    private func requestAuthorization() {
        SFSpeechRecognizer.requestAuthorization { authStatus in
            DispatchQueue.main.async {
                self.isAuthorized = (authStatus == .authorized)
            }
        }
    }
    
    // 2. 음성 인식 시작
    func startTranscribing() {
        guard isAuthorized, let recognizer = speechRecognizer, recognizer.isAvailable else { return }
        
        do {
            recognitionTask?.cancel()
            recognitionTask = nil
            
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
            
            recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
            guard let request = recognitionRequest else { return }
            request.shouldReportPartialResults = true
            
            let inputNode = audioEngine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
                request.append(buffer)
                self?.sampleLevel(buffer: buffer)
            }
            
            audioEngine.prepare()
            try audioEngine.start()
            
            isRecording = true
            recognizedText = "듣고 있습니다..."
            
            // 인식 결과 실시간 업데이트
            recognitionTask = recognizer.recognitionTask(with: request) { result, error in
                if let result = result {
                    DispatchQueue.main.async {
                        // 사용자가 말하고 있는 문장을 실시간으로 저장
                        self.recognizedText = result.bestTranscription.formattedString
                    }
                }
                
                if error != nil || result?.isFinal == true {
                    self.stopTranscribing()
                }
            }
        } catch {
            print("음성 인식 시작 실패: \(error)")
            stopTranscribing()
        }
    }
    
    // 3. 음성 인식 중지
    func stopTranscribing() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()

        DispatchQueue.main.async {
            self.isRecording = false
            self.audioLevels = []
        }
    }

    // 4. 오디오 레벨 샘플링
    private func sampleLevel(buffer: AVAudioPCMBuffer) {
        guard let data = buffer.floatChannelData?[0] else { return }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return }
        var sum: Float = 0
        for i in 0..<count { sum += data[i] * data[i] }
        let rms = sqrt(sum / Float(count))
        let normalized = min(1.0, rms * 20)
        DispatchQueue.main.async {
            self.audioLevels.append(normalized)
            if self.audioLevels.count > 40 { self.audioLevels.removeFirst() }
        }
    }
}
