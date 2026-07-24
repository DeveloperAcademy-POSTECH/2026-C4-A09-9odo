//
//  _odoWidget.swift
//  9odoWidget
//
//  Created by 김나영 on 7/21/26.
//

// SimpleEntry: 변수들을 담는 모델 역할..?
// Provider: 뷰모델 역할..?
// EntryView: 뷰 역할

import WidgetKit
import SwiftUI

struct SimpleEntry: TimelineEntry {
    let date: Date
    let nextAlarmTime: Date?
    let isMissionDoneToday: Bool
    let nextMissionPhrase: String?
    let startDate: Date?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), nextAlarmTime: Date().addingTimeInterval(3600), isMissionDoneToday: false, nextMissionPhrase: "테스트 미션", startDate: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        let entry = SimpleEntry(date: Date(), nextAlarmTime: Date().addingTimeInterval(3600), isMissionDoneToday: false, nextMissionPhrase: "테스트 미션", startDate: Date())
        completion(entry)
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        
        // 1. 공용 우체통 열기
        let sharedDefaults = UserDefaults(suiteName: "group.com.9r.9odo")
        
        // 2. 데이터 꺼내기 (없을 수도 있으니 안전하게 꺼냄)
        let savedAlarmTime = sharedDefaults?.object(forKey: "nextAlarmTime") as? Date
        let isDone = sharedDefaults?.bool(forKey: "isMissionDoneToday") ?? false
        let savedMission = sharedDefaults?.string(forKey: "nextMissionPhrase")
        let savedStartDate = sharedDefaults?.object(forKey: "startDate") as? Date
        
        // 3. Entry에 담기
        let entry = SimpleEntry(date: Date(), nextAlarmTime: savedAlarmTime, isMissionDoneToday: isDone, nextMissionPhrase: savedMission, startDate: savedStartDate)

        // 4. 타임라인 반환 (.never: 자기 혼자 새로고침 안 함. 앱에서 신호 줄 때만 새로고침 됨)
        let timeline = Timeline(entries: [entry], policy: .never)
        completion(timeline)
    }

//    func relevances() async -> WidgetRelevances<ConfigurationAppIntent> {
//        // Generate a list containing the contexts this widget is relevant in.
//    }
}

struct _odoWidgetEntryView : View {
    var entry: Provider.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if entry.isMissionDoneToday {
                // 경우 1. 오늘 미션을 끝냈을 때
                Text("축하해요!")
                    .font(.headline)
                Text("오늘 계획한 일을 모두 끝냈어요")
                    .font(.caption)
                    .foregroundColor(.gray)
                
            } else if let endDate = entry.nextAlarmTime, let startDate = entry.startDate {
                // 경우 2. 예정된 알람이 있을 때
                Text(entry.nextMissionPhrase ?? "알람")
                    .font(.headline)
                    .fontWeight(.bold)
                    .lineLimit(2)
                
                Text("\(startDate.formatted(date: .omitted, time: .shortened)) - \(endDate.formatted(date: .omitted, time: .shortened))")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                
                Spacer()
                
                HStack(alignment: .bottom) {
                    // 실시간 카운트다운 (시간 텍스트)
                    Text(endDate, style: .timer)
                        .font(.system(size: 32, weight: .bold))
                        .monospacedDigit() // 숫자가 바뀔 때 좌우로 안 흔들리게 고정 폭 설정
                    
                    Spacer()
                    
                    // 완료 체크 버튼
                    // TODO: Button(intent:)를 써야 실제로 동작. 여긴 일단 UI만
                    Image(systemName: "checkmark")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                
                // 실시간 프로그레스 바
                ProgressView(
                    timerInterval: startDate...endDate,
                    countsDown: false
                )
                .tint(.blue)
                
            } else {
                // 경우 3. 설정된 알람이 없을 때
                Text("시작해 볼까요?")
                    .font(.headline)
                    .foregroundColor(.gray)
                Text("설정된 알람이 없어요\n새로운 일을 계획해 보세요")
                    .font(.caption2)
                    .foregroundColor(.gray)
            }
        }
        
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(Color(uiColor: .systemBackground), for: .widget)
    }
}

struct _odoWidget: Widget {
    let kind: String = "_odoWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            _odoWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("9odo 예약 알람")
        .description("다음 기상 시간과 미션 상태를 확인할 수 있습니다.")
        // 크기 지원
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) {
    _odoWidget()
} timeline: {
    SimpleEntry(date: .now, nextAlarmTime: Date(), isMissionDoneToday: false, nextMissionPhrase: "", startDate: Date())
}
