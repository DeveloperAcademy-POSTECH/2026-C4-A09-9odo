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
            // AlarmKit 취소
            try? AlarmManager.shared.cancel(id: uuid)

            // 그룹에서 제거
            if let (group, _) = AlarmGroupStore.findEntry(alarmID: uuid) {
                removeEntryFromGroup(alarmID: uuid, group: group)
            }

            print("미션 성공! 알람 종료됨")
        }

        DispatchQueue.main.async {
            self.isMissionCompleted = true
        }
    }

    // MARK: - 그룹에서 완료된 알람 제거
    private func removeEntryFromGroup(alarmID: UUID, group: AlarmGroupRecord) {
        let remaining = group.entries.filter { $0.alarmID != alarmID }

        if remaining.isEmpty {
            AlarmGroupStore.removeGroup(groupID: group.groupID)
        } else {
            let updated = AlarmGroupRecord(
                groupID: group.groupID,
                entries: remaining,
                hour: group.hour,
                minute: group.minute,
                isRepeat: group.isRepeat,
                missionPhrase: group.missionPhrase,
                soundFileName: group.soundFileName
            )
            AlarmGroupStore.updateGroup(updated)
        }
    }
}
