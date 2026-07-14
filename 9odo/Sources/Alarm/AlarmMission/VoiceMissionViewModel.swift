//
//  VoiceMissionViewModel.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//


import Foundation
import Observation
import AlarmKit

@Observable
class VoiceMissionViewModel {
    var speechManager = SpeechRecognizerManager()
    var targetMissionText: String = "나는 오늘 하루도 최선을 다할 것이다"
    var isMissionCompleted: Bool = false
    
    private var alarmID: String?
    
    init(alarmID: String? = nil) {
        self.alarmID = alarmID
        if let id = alarmID,
           let saved = UserDefaults.standard.string(forKey: "missionPhrase_\(id)") {
            self.targetMissionText = saved
        }
    }
    
    // MARK: - 버튼 액션 (녹음 시작/종료)
    func toggleRecording() {
        if speechManager.isRecording {
            speechManager.stopTranscribing()
        } else {
            speechManager.startTranscribing()
        }
    }
    
    // MARK: - 정답 판별 로직
    func checkMissionSuccess(recognizedText: String) {
        // 음성 인식은 띄어쓰기가 완벽하지 않을 수 있음
        // -> 띄어쓰기를 모두 제거하고 비교
        let formattedTarget = targetMissionText.replacingOccurrences(of: " ", with: "")
        let formattedRecognized = recognizedText.replacingOccurrences(of: " ", with: "")
        
        // 인식된 텍스트 안에 정답 문구가 포함되어 있으면 성공
        if formattedRecognized.contains(formattedTarget) {
            completeMission()
        }
    }
    
    // MARK: - 미션 성공 및 알람 종료 로직
    private func completeMission() {
        speechManager.stopTranscribing()
        
        // 알람 끄기
        if let idString = alarmID, let uuid = UUID(uuidString: idString) {
            do {
                try AlarmManager.shared.cancel(id: uuid)
                print("미션 성공! 알람 종료됨")
            } catch {
                print("알람 종료 실패: \(error)")
            }
        }
        
        DispatchQueue.main.async {
            self.isMissionCompleted = true
        }
    }
}
