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

@Observable 
class AlarmViewModel {
    var wakeUpTime: Date = Date()
    var scheduledAlarms: [Alarm] = []
    var isAuthorized: Bool = false
    
    var audioManager = AudioRecorderManager()
    
    var showVoiceMission: Bool = false
    var activeAlarmID: String? = nil
    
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
        let soundName = audioManager.soundFileName
        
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
        
        let time = Alarm.Schedule.Relative.Time(
            hour: Calendar.current.component(.hour, from: wakeUpTime),
            minute: Calendar.current.component(.minute, from: wakeUpTime)
        )
        
        let configuration = AlarmManager.AlarmConfiguration<MissionMetadata>(
            schedule: .relative(.init(time: time)),
            attributes: attributes,
            secondaryIntent: OpenMissionIntent(alarmID: alarmID.uuidString),
            sound: .named(soundName)
        )
        
        do {
            let _ = try await alarmManager.schedule(id: alarmID, configuration: configuration)
            print("알람 예약 완료: \(wakeUpTime)")
            fetchAlarms()
            
            DispatchQueue.main.async {
                self.audioManager.hasRecorded = false
            }
        } catch {
            print("알람 예약 실패: \(error)")
        }
    }
    
    func deleteAlarm(id: UUID) {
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
