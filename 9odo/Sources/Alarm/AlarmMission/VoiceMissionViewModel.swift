//
//  VoiceMissionViewModel.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//

import Foundation
import Observation
import AlarmKit
import SwiftUI
import ActivityKit

@Observable
class VoiceMissionViewModel {
    var speechManager = SpeechRecognizerManager()
    var targetMissionText: String = "나는 오늘 하루도 최선을 다할 것이다"
    var isMissionCompleted: Bool = false

    private var alarmID: String?

    init(alarmID: String? = nil) {
        self.alarmID = alarmID

        // 이 알람이 속한 그룹의 미션 문구 로드
        if let id = alarmID, let uuid = UUID(uuidString: id),
           let (group, _) = AlarmGroupStore.findEntry(alarmID: uuid) {
            self.targetMissionText = group.missionPhrase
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

    // VoiceMissionView에서도 동일하게 호출 가능하도록 alias
    func toggle() { toggleRecording() }

    // MARK: - 정답 판별 로직
    func checkMissionSuccess(recognizedText: String) {
        let formattedTarget = targetMissionText.replacingOccurrences(of: " ", with: "")
        let formattedRecognized = recognizedText.replacingOccurrences(of: " ", with: "")

        if formattedRecognized.contains(formattedTarget) {
            completeMission()
        }
    }

    // MARK: - 미션 성공 및 알람 종료 로직
    private func completeMission() {
        speechManager.stopTranscribing()

        if let idString = alarmID, let uuid = UUID(uuidString: idString) {
            // AlarmKit 알람만 취소 — 그룹 레코드는 reschedule/포기 흐름에서 처리
            try? AlarmManager.shared.cancel(id: uuid)
            print("미션 성공! 알람 종료됨")
        }

        DispatchQueue.main.async {
            self.isMissionCompleted = true
        }
    }
}
