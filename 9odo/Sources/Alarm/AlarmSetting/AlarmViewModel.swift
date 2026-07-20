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

// MARK: - 요일 (AlarmKit에 weekly 없어서 직접 정의)

enum AlarmWeekday: Int, CaseIterable, Identifiable, Hashable, Codable {
    case sunday = 1, monday = 2, tuesday = 3, wednesday = 4
    case thursday = 5, friday = 6, saturday = 7

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .sunday:    return "일"
        case .monday:    return "월"
        case .tuesday:   return "화"
        case .wednesday: return "수"
        case .thursday:  return "목"
        case .friday:    return "금"
        case .saturday:  return "토"
        }
    }

    /// 이 요일의 다음 발생 Date 계산
    func nextOccurrenceDate(hour: Int, minute: Int) -> Date {
        let calendar = Calendar.current
        let now = Date()
        let todayWeekday = calendar.component(.weekday, from: now)

        var daysUntil = (rawValue - todayWeekday + 7) % 7

        // 오늘이면 시간이 이미 지났는지 확인
        if daysUntil == 0 {
            let todayAtTime = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now)!
            if todayAtTime <= now { daysUntil = 7 }
        }

        let targetDay = calendar.date(byAdding: .day, value: daysUntil, to: calendar.startOfDay(for: now))!
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: targetDay)!
    }
}

// MARK: - 알람 그룹 (요일별로 묶인 알람 세트)

struct AlarmGroupRecord: Codable, Identifiable {
    let groupID: UUID
    var id: UUID { groupID }
    let entries: [AlarmEntry]   // 요일별 alarmID
    let hour: Int
    let minute: Int
    let isRepeat: Bool
    let missionPhrase: String
    let soundFileName: String

    struct AlarmEntry: Codable {
        let alarmID: UUID
        let weekday: AlarmWeekday
    }

    var sortedWeekdays: [AlarmWeekday] {
        AlarmWeekday.allCases.filter { day in entries.contains { $0.weekday == day } }
    }
}

// MARK: - MissionPhrase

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

// MARK: - AlarmViewModel

@Observable
class AlarmViewModel {
    var wakeUpTime: Date = Date()
    var scheduledGroups: [AlarmGroupRecord] = []
    var isAuthorized: Bool = false

    var audioManager = AudioRecorderManager()

    var showVoiceMission: Bool = false
    var activeAlarmID: String? = nil

    var selectedPhrase: MissionPhrase = MissionPhrase.allPhrases[0]
    var customPhraseText: String = ""

    // 요일 선택 (단일 선택)
    var selectedWeekday: AlarmWeekday = .monday
    // 1회 알람 — 미션 완료 시 자동 취소
    let isRepeat: Bool = false

    var activePhraseText: String {
        selectedPhrase.isCustom ? customPhraseText : selectedPhrase.text
    }

    // UI 관여 x
    @ObservationIgnored private let alarmManager = AlarmManager.shared

    // MARK: - 권한 / 목록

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
        DispatchQueue.main.async {
            self.scheduledGroups = AlarmGroupStore.loadGroups()
        }
    }

    // MARK: - 알람 예약

    func scheduleAlarm() async {
        let groupID = UUID()
        let hour = Calendar.current.component(.hour, from: wakeUpTime)
        let minute = Calendar.current.component(.minute, from: wakeUpTime)

        // 사운드 파일 설정
        let fileManager = FileManager.default
        let soundsURL = fileManager.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Sounds")
        let tempURL = soundsURL.appendingPathComponent(audioManager.soundFileName)
<<<<<<< Updated upstream
        let soundFileName = "mission_record_\(groupID.uuidString).m4a"
        let soundURL = soundsURL.appendingPathComponent(soundFileName)
=======
        let uniqueSoundName = "mission_record_\(alarmID.uuidString).m4a"
        let uniqueURL = soundsURL.appendingPathComponent(uniqueSoundName)
        
        // Calendar를 이용해 동적인 특정 날짜 조립
        var components = Calendar.current.dateComponents([.month, .day, .hour, .minute], from: wakeUpTime)
        
        // 현재 연도를 동적으로 가져와서 할당
        components.year = Calendar.current.component(.year, from: Date())
        
        guard let targetDate = Calendar.current.date(from: components) else { return }
>>>>>>> Stashed changes

        do {
            try fileManager.moveItem(at: tempURL, to: soundURL)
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

<<<<<<< Updated upstream
        // 선택된 요일 하나에 대해 .fixed 알람 예약
        let alarmID = UUID()
        let fireDate = selectedWeekday.nextOccurrenceDate(hour: hour, minute: minute)

        let configuration = AlarmManager.AlarmConfiguration<MissionMetadata>(
            schedule: .fixed(fireDate),
=======
//        let time = Alarm.Schedule.Relative.Time(
//            hour: Calendar.current.component(.hour, from: wakeUpTime),
//            minute: Calendar.current.component(.minute, from: wakeUpTime)
//        )

        let configuration = AlarmManager.AlarmConfiguration<MissionMetadata>(
            schedule: .fixed(targetDate),
>>>>>>> Stashed changes
            attributes: attributes,
            secondaryIntent: OpenMissionIntent(alarmID: alarmID.uuidString),
            sound: .named(soundFileName)
        )

        do {
            let _ = try await alarmManager.schedule(id: alarmID, configuration: configuration)
            print("알람 예약: \(selectedWeekday.label) \(String(format: "%02d:%02d", hour, minute)) → \(fireDate)")

            let group = AlarmGroupRecord(
                groupID: groupID,
                entries: [AlarmGroupRecord.AlarmEntry(alarmID: alarmID, weekday: selectedWeekday)],
                hour: hour,
                minute: minute,
                isRepeat: isRepeat,
                missionPhrase: activePhraseText,
                soundFileName: soundFileName
            )
            AlarmGroupStore.saveGroup(group)

            fetchAlarms()
            DispatchQueue.main.async {
                self.audioManager.hasRecorded = false
            }
        } catch {
            print("알람 예약 실패: \(error)")
            try? fileManager.removeItem(at: soundURL)
        }
    }

    // MARK: - 알람 그룹 삭제

    func deleteAlarmGroup(groupID: UUID) {
        guard let group = AlarmGroupStore.loadGroups().first(where: { $0.groupID == groupID }) else { return }

        // 모든 AlarmKit 알람 취소
        for entry in group.entries {
            try? alarmManager.cancel(id: entry.alarmID)
        }

        // 사운드 파일 삭제
        let soundsURL = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Sounds")
        try? FileManager.default.removeItem(at: soundsURL.appendingPathComponent(group.soundFileName))

        AlarmGroupStore.removeGroup(groupID: groupID)
        fetchAlarms()
    }

    // MARK: - Intent 신호 처리

    func handleMissionIntent(notification: Notification) {
        if let idString = notification.object as? String {
            self.activeAlarmID = idString
        }
        self.showVoiceMission = true
    }
}

// MARK: - 그룹 저장소 (UserDefaults)

enum AlarmGroupStore {
    private static let key = "alarmGroups"

    static func loadGroups() -> [AlarmGroupRecord] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let groups = try? JSONDecoder().decode([AlarmGroupRecord].self, from: data) else {
            return []
        }
        return groups
    }

    static func saveGroup(_ group: AlarmGroupRecord) {
        var groups = loadGroups()
        groups.append(group)
        if let data = try? JSONEncoder().encode(groups) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func updateGroup(_ group: AlarmGroupRecord) {
        var groups = loadGroups()
        if let idx = groups.firstIndex(where: { $0.groupID == group.groupID }) {
            groups[idx] = group
        }
        if let data = try? JSONEncoder().encode(groups) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func removeGroup(groupID: UUID) {
        var groups = loadGroups()
        groups.removeAll { $0.groupID == groupID }
        if let data = try? JSONEncoder().encode(groups) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    /// alarmID로 해당 그룹과 entry 찾기
    static func findEntry(alarmID: UUID) -> (group: AlarmGroupRecord, entry: AlarmGroupRecord.AlarmEntry)? {
        for group in loadGroups() {
            if let entry = group.entries.first(where: { $0.alarmID == alarmID }) {
                return (group, entry)
            }
        }
        return nil
    }
}
