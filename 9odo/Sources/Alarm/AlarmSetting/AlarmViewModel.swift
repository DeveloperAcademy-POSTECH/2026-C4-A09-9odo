//
//  AlarmViewModel.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//


import Foundation
import AlarmKit
import Observation
import SwiftUI
import ActivityKit

struct MissionPhrase: Identifiable, Hashable {
    let id: Int
    let text: String
    let isCustom: Bool

    static let allPhrases: [MissionPhrase] = [
        MissionPhrase(id: 0, text: "나는 오늘 하루도 최선을 다할 것이다", isCustom: false),
        MissionPhrase(id: 1, text: "오늘도 활기차게 시작하자", isCustom: false),
        MissionPhrase(id: 2, text: "할 수 있다 해낼 수 있다", isCustom: false),
        MissionPhrase(id: 3, text: "나는 무엇이든 이루어낼 수 있다", isCustom: false),
        MissionPhrase(id: 4, text: "오늘의 나는 어제보다 더 강하다", isCustom: false),
        MissionPhrase(id: 5, text: "직접 입력", isCustom: true)
    ]
}

@Observable
class AlarmViewModel {
    var wakeUpTime: Date = Date()
    var scheduledAlarms: [Alarm] = []
    var isAuthorized: Bool = false

    var audioManager = AudioRecorderManager()

    var showVoiceMission: Bool = false
    var activeAlarmID: String? = nil

    var selectedPhrase: MissionPhrase = MissionPhrase.allPhrases[0]
    var customPhraseText: String = ""

    var activePhraseText: String {
        selectedPhrase.isCustom ? customPhraseText : selectedPhrase.text
    }
    
    // UI 관여 x
    @ObservationIgnored private let alarmManager = AlarmManager.shared
    
    // MARK: - Intent 기능
    func requestAuthorization() async {
        do {
            let state = try await alarmManager.requestAuthorization()
            await MainActor.run {
                self.isAuthorized = (state == .authorized)
            }
        } catch {
            print("권한 요청 실패: \(error)")
        }
    }
    
    func fetchAlarms() {
        do {
            let alarms = try alarmManager.alarms
            DispatchQueue.main.async {
                self.scheduledAlarms = alarms
            }
        } catch {
            print("알람 목록 불러오기 실패: \(error)")
        }
    }
    
    func scheduleAlarm() async {
        let alarmID = UUID()
        let hour = Calendar.current.component(.hour, from: wakeUpTime)
        let minute = Calendar.current.component(.minute, from: wakeUpTime)

        // 임시 파일을 alarmID 기반 고유 파일명으로 rename
        let fileManager = FileManager.default
        let soundsURL = fileManager.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Sounds")
        let tempURL = soundsURL.appendingPathComponent(audioManager.soundFileName)
        let uniqueSoundName = "mission_record_\(alarmID.uuidString).m4a"
        let uniqueURL = soundsURL.appendingPathComponent(uniqueSoundName)
        
        // Calendar를 이용해 동적인 특정 날짜 조립
        var components = Calendar.current.dateComponents([.month, .day, .hour, .minute], from: wakeUpTime)
        
        // 현재 연도를 동적으로 가져와서 할당
        components.year = Calendar.current.component(.year, from: Date())
        
        guard let targetDate = Calendar.current.date(from: components) else { return }

        do {
            try fileManager.moveItem(at: tempURL, to: uniqueURL)
        } catch {
            print("사운드 파일 이동 실패: \(error)")
            return
        }

        let alertContent = AlarmPresentation.Alert(
            title: "다짐을 외칠 시간입니다",
            secondaryButton: AlarmButton(text: "다짐 외치러 가기", textColor: .white, systemImageName: "mic.fill"),
            secondaryButtonBehavior: .custom
        )

        let attributes = AlarmAttributes<MissionMetadata>(
            presentation: AlarmPresentation(alert: alertContent),
            metadata: MissionMetadata(),
            tintColor: .blue
        )

//        let time = Alarm.Schedule.Relative.Time(
//            hour: Calendar.current.component(.hour, from: wakeUpTime),
//            minute: Calendar.current.component(.minute, from: wakeUpTime)
//        )

        let configuration = AlarmManager.AlarmConfiguration<MissionMetadata>(
//            schedule: .relative(.init(time: time)),
            schedule: .fixed(targetDate),
            attributes: attributes,
            secondaryIntent: OpenMissionIntent(alarmID: alarmID.uuidString),
            sound: .named(uniqueSoundName)
        )

        do {
            let _ = try await alarmManager.schedule(id: alarmID, configuration: configuration)
            print("알람 예약 완료: \(wakeUpTime), 사운드: \(uniqueSoundName)")

            // 알람별 미션 문구 저장
            UserDefaults.standard.set(activePhraseText, forKey: "missionPhrase_\(alarmID.uuidString)")

            fetchAlarms()

            DispatchQueue.main.async {
                self.audioManager.hasRecorded = false
            }
        } catch {
            print("알람 예약 실패: \(error)")
            // 예약 실패 시 파일 정리
            try? fileManager.removeItem(at: uniqueURL)
        }
    }

    func deleteAlarm(id: UUID) {
        // 알람 삭제 시 사운드 파일 + 미션 문구 같이 정리
        let fileManager = FileManager.default
        let soundsURL = fileManager.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Sounds")
        let soundURL = soundsURL.appendingPathComponent("mission_record_\(id.uuidString).m4a")
        try? fileManager.removeItem(at: soundURL)
        UserDefaults.standard.removeObject(forKey: "missionPhrase_\(id.uuidString)")

        do {
            try alarmManager.cancel(id: id)
            fetchAlarms()
        } catch {
            print("알람 삭제 실패: \(error)")
        }
    }
    
    // MARK: - Intent 신호 처리 로직
    func handleMissionIntent(notification: Notification) {
        if let idString = notification.object as? String {
            self.activeAlarmID = idString
        }
        self.showVoiceMission = true
    }
}
