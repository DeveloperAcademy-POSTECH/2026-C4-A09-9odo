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
import WidgetKit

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
    let entries: [AlarmEntry]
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

// MARK: - AlarmViewModel

@Observable
class AlarmViewModel {
    var wakeUpTime: Date = Date().addingTimeInterval(3 * 60)
    var scheduledGroups: [AlarmGroupRecord] = []
    var isAuthorized: Bool = false

    var audioManager = AudioRecorderManager()

    var showVoiceMission: Bool = false
    var activeAlarmID: String? = nil

    // 요일 선택 (TodoListView에서 설정) — 기본값: 오늘 요일
    var selectedWeekday: AlarmWeekday = AlarmWeekday(rawValue: Calendar.current.component(.weekday, from: Date())) ?? .monday
    let isRepeat: Bool = false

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
    /// todoTitle: 선택한 투두의 제목 (미션 문구로 사용)
    /// completion: 성공 시 (groupID, fireDate) 반환
    func scheduleAlarm(todoTitle: String, completion: ((UUID, Date) -> Void)? = nil) async {
        let groupID = UUID()
        let hour = Calendar.current.component(.hour, from: wakeUpTime)
        let minute = Calendar.current.component(.minute, from: wakeUpTime)

        let fileManager = FileManager.default
        let soundsURL = fileManager.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Sounds")
        let tempURL = soundsURL.appendingPathComponent(audioManager.soundFileName)
        let soundFileName = "mission_record_\(groupID.uuidString).m4a"
        let soundURL = soundsURL.appendingPathComponent(soundFileName)

        do {
            try fileManager.moveItem(at: tempURL, to: soundURL)
        } catch {
            print("사운드 파일 이동 실패: \(error)")
            return
        }

        let alertContent = AlarmPresentation.Alert(
            title: "약속한 시간이 되었습니다",
            secondaryButton: AlarmButton(text: "다짐 외치러 가기", textColor: .white, systemImageName: "mic.fill"),
            secondaryButtonBehavior: .custom
        )
        let attributes = AlarmAttributes<MissionMetadata>(
            presentation: AlarmPresentation(alert: alertContent),
            metadata: MissionMetadata(),
            tintColor: .blue
        )

        let alarmID = UUID()
        let fireDate = selectedWeekday.nextOccurrenceDate(hour: hour, minute: minute)

        let configuration = AlarmManager.AlarmConfiguration<MissionMetadata>(
            schedule: .fixed(fireDate),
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
                missionPhrase: todoTitle,
                soundFileName: soundFileName
            )
            AlarmGroupStore.saveGroup(group)
            fetchAlarms()

            await MainActor.run {
                self.audioManager.hasRecorded = false
                completion?(groupID, fireDate)
            }
            
            if let sharedDefaults = UserDefaults(suiteName: "group.com.9r.9odo") {
                // 위젯에서 읽을 수 있도록 다음 알람 시간 및 태스크 이름을 저장
                sharedDefaults.set(fireDate, forKey: "nextAlarmTime")
                sharedDefaults.set(todoTitle, forKey: "nextMissionPhrase")
                
                // TODO: (임시) 오늘 미션을 완료했는지 여부도 일단 false로 초기화
                sharedDefaults.set(false, forKey: "isMissionDoneToday")
                
                // 위젯에게 데이터가 바뀌었으니 화면 새로고침하라고 신호를 보냄
                WidgetCenter.shared.reloadAllTimelines()
            }
        } catch {
            print("알람 예약 실패: \(error)")
            try? fileManager.removeItem(at: soundURL)
        }
    }

    // MARK: - 알람 재설정 (기존 사운드 파일 재사용)

    @discardableResult
    func rescheduleAlarm(groupID: UUID, newFireDate: Date, completion: ((UUID, Date) -> Void)? = nil) async -> Bool {
        let allGroups = AlarmGroupStore.loadGroups()
        print("rescheduleAlarm: 찾는 groupID=\(groupID), 저장된 그룹 수=\(allGroups.count)")
        guard let oldGroup = allGroups.first(where: { $0.groupID == groupID }) else {
            print("rescheduleAlarm: 그룹을 찾지 못함")
            return false
        }

        // 기존 알람 취소
        for entry in oldGroup.entries {
            try? alarmManager.cancel(id: entry.alarmID)
        }

        let newGroupID = UUID()
        let newAlarmID = UUID()

        // 최소 2분 앞으로 보장
        let safeFireDate = max(newFireDate, Date().addingTimeInterval(2 * 60))

        // 사운드 파일 존재 여부 확인
        let soundsURL = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Sounds")
        let soundFileURL = soundsURL.appendingPathComponent(oldGroup.soundFileName)
        let soundFileExists = FileManager.default.fileExists(atPath: soundFileURL.path)
        print("rescheduleAlarm: 사운드 파일 존재=\(soundFileExists), 경로=\(soundFileURL.path)")
        print("rescheduleAlarm: 새 알람 시간=\(safeFireDate)")

        let alertContent = AlarmPresentation.Alert(
            title: "약속한 시간이 되었습니다",
            secondaryButton: AlarmButton(text: "다짐 외치러 가기", textColor: .white, systemImageName: "mic.fill"),
            secondaryButtonBehavior: .custom
        )
        let attributes = AlarmAttributes<MissionMetadata>(
            presentation: AlarmPresentation(alert: alertContent),
            metadata: MissionMetadata(),
            tintColor: .blue
        )

        // 사운드 파일이 있으면 사용, 없으면 사운드 없이 예약
        let configuration: AlarmManager.AlarmConfiguration<MissionMetadata>
        if soundFileExists {
            configuration = AlarmManager.AlarmConfiguration<MissionMetadata>(
                schedule: .fixed(safeFireDate),
                attributes: attributes,
                secondaryIntent: OpenMissionIntent(alarmID: newAlarmID.uuidString),
                sound: .named(oldGroup.soundFileName)
            )
        } else {
            configuration = AlarmManager.AlarmConfiguration<MissionMetadata>(
                schedule: .fixed(safeFireDate),
                attributes: attributes,
                secondaryIntent: OpenMissionIntent(alarmID: newAlarmID.uuidString)
            )
        }

        do {
            let _ = try await alarmManager.schedule(id: newAlarmID, configuration: configuration)

            AlarmGroupStore.removeGroup(groupID: groupID)

            let cal = Calendar.current
            let weekdayValue = cal.component(.weekday, from: safeFireDate)
            let newWeekday = AlarmWeekday(rawValue: weekdayValue) ?? selectedWeekday

            let newGroup = AlarmGroupRecord(
                groupID: newGroupID,
                entries: [AlarmGroupRecord.AlarmEntry(alarmID: newAlarmID, weekday: newWeekday)],
                hour: cal.component(.hour, from: safeFireDate),
                minute: cal.component(.minute, from: safeFireDate),
                isRepeat: isRepeat,
                missionPhrase: oldGroup.missionPhrase,
                soundFileName: soundFileExists ? oldGroup.soundFileName : ""
            )
            AlarmGroupStore.saveGroup(newGroup)
            fetchAlarms()

            await MainActor.run {
                completion?(newGroupID, safeFireDate)
            }
            print("rescheduleAlarm: 성공 → \(safeFireDate)")
            return true
        } catch {
            print("rescheduleAlarm: 실패 타입=\(type(of: error)), 메시지=\(error)")
            return false
        }
    }

    // MARK: - 알람 그룹 삭제

    func deleteAlarmGroup(groupID: UUID) {
        guard let group = AlarmGroupStore.loadGroups().first(where: { $0.groupID == groupID }) else { return }

        for entry in group.entries {
            try? alarmManager.cancel(id: entry.alarmID)
        }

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

// MARK: - 그룹 저장소 (파일 기반 — SIGKILL에도 안전)

enum AlarmGroupStore {
    private static var storeURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("alarmGroups.json")
    }

    static func loadGroups() -> [AlarmGroupRecord] {
        guard let data = try? Data(contentsOf: storeURL),
              let groups = try? JSONDecoder().decode([AlarmGroupRecord].self, from: data) else {
            return []
        }
        return groups
    }

    private static func persist(_ groups: [AlarmGroupRecord]) {
        if let data = try? JSONEncoder().encode(groups) {
            try? data.write(to: storeURL, options: .atomic)
        }
    }

    static func saveGroup(_ group: AlarmGroupRecord) {
        var groups = loadGroups()
        groups.append(group)
        persist(groups)
        print("AlarmGroupStore: 저장 완료 (총 \(groups.count)개)")
    }

    static func updateGroup(_ group: AlarmGroupRecord) {
        var groups = loadGroups()
        if let idx = groups.firstIndex(where: { $0.groupID == group.groupID }) {
            groups[idx] = group
        }
        persist(groups)
    }

    static func removeGroup(groupID: UUID) {
        var groups = loadGroups()
        groups.removeAll { $0.groupID == groupID }
        persist(groups)
    }

    static func findEntry(alarmID: UUID) -> (group: AlarmGroupRecord, entry: AlarmGroupRecord.AlarmEntry)? {
        for group in loadGroups() {
            if let entry = group.entries.first(where: { $0.alarmID == alarmID }) {
                return (group, entry)
            }
        }
        return nil
    }
}
