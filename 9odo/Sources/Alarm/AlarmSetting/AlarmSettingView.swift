//
//  AlarmMainView.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//

import SwiftUI
import AlarmKit
internal import Combine

struct AlarmSettingView: View {
    @State private var viewModel = AlarmViewModel()

    var body: some View {
        TabView {
            AlarmConfigTab(viewModel: viewModel)
                .tabItem {
                    Label("알람 설정", systemImage: "alarm")
                }

            AlarmListTab(viewModel: viewModel)
                .tabItem {
                    Label("예약 알람", systemImage: "list.bullet")
                }
        }
        .onAppear {
            Task {
                await viewModel.requestAuthorization()
                viewModel.fetchAlarms()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: Notification.Name("ShowVoiceMission"))
                .receive(on: RunLoop.main)
        ) { notification in
            viewModel.handleMissionIntent(notification: notification)
        }
        .fullScreenCover(isPresented: $viewModel.showVoiceMission) {
            VoiceMissionView(alarmID: viewModel.activeAlarmID) {
                viewModel.fetchAlarms()
            }
        }
    }
}

// MARK: - 알람 설정 탭
struct AlarmConfigTab: View {
    var viewModel: AlarmViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // 시간 선택
//                    DatePicker("기상 시간", selection: Binding(get: { viewModel.wakeUpTime }, set: { viewModel.wakeUpTime = $0 }), displayedComponents: .hourAndMinute)
//                        .datePickerStyle(.wheel)
//                        .labelsHidden()
//                        .frame(height: 200)
                    
                    VStack(spacing: 4) {
                        Text("날짜 및 시간")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        DatePicker(
                            "날짜 및 시간 선택",
                            selection: Binding(
                                get: { viewModel.wakeUpTime },
                                set: { viewModel.wakeUpTime = $0 }
                            ),
                            in: Date()..., // 현재 시간 이전(과거)은 선택할 수 없도록
                            displayedComponents: [.date, .hourAndMinute] // 날짜와 시간을 모두 표시
                        )
                        .datePickerStyle(.compact)
                        .labelsHidden()
                    }

                    // 요일 선택 (단일)
                    VStack(spacing: 8) {
                        Text("요일 선택")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        HStack(spacing: 8) {
                            ForEach(AlarmWeekday.allCases) { weekday in
                                let isSelected = viewModel.selectedWeekday == weekday
                                Button(action: {
                                    viewModel.selectedWeekday = weekday
                                }) {
                                    Text(weekday.label)
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                        .frame(width: 36, height: 36)
                                        .background(isSelected ? Color.blue : Color.gray.opacity(0.15))
                                        .foregroundColor(isSelected ? .white : .gray)
                                        .clipShape(Circle())
                                }
                            }
                        }
                    }

                    // 미션 문구 선택
                    VStack(spacing: 4) {
                        Text("미션 문구 선택")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        Picker("문구", selection: Binding(get: { viewModel.selectedPhrase }, set: { viewModel.selectedPhrase = $0 })) {
                            ForEach(MissionPhrase.allPhrases) { phrase in
                                Text(phrase.text).tag(phrase)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(height: 100)
                        .clipped()

                        if viewModel.selectedPhrase.isCustom {
                            TextField("직접 입력해주세요", text: Binding(get: { viewModel.customPhraseText }, set: { viewModel.customPhraseText = $0 }))
                                .textFieldStyle(.roundedBorder)
                                .padding(.horizontal, 4)
                                .transition(.opacity)
                        }
                    }
                    .animation(.easeInOut, value: viewModel.selectedPhrase.isCustom)

                    // BGM 선택
                    VStack(spacing: 4) {
                        Text("BGM 선택")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        Picker("BGM", selection: Binding(
                            get: { viewModel.audioManager.selectedBGM },
                            set: { viewModel.audioManager.selectBGM($0) }
                        )) {
                            ForEach(BGMTrack.allTracks) { bgm in
                                Text(bgm.name).tag(bgm)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(height: 100)
                        .clipped()
                    }
                    .disabled(viewModel.audioManager.isRecording || viewModel.audioManager.isMixing)

                    Button(action: {
                        viewModel.audioManager.toggleBGMPreview(viewModel.audioManager.selectedBGM)
                    }) {
                        Label(
                            viewModel.audioManager.previewingBGM == viewModel.audioManager.selectedBGM ? "미리듣기 정지" : "미리듣기",
                            systemImage: viewModel.audioManager.previewingBGM == viewModel.audioManager.selectedBGM ? "stop.circle.fill" : "play.circle.fill"
                        )
                        .font(.caption)
                        .foregroundColor(.blue)
                    }
                    .disabled(viewModel.audioManager.isRecording || viewModel.audioManager.isMixing)

                    // 녹음 버튼
                    VStack(spacing: 10) {
                        Button(action: {
                            viewModel.audioManager.toggleRecording()
                        }) {
                            ZStack {
                                Circle()
                                    .fill(viewModel.audioManager.isRecording ? Color.red : (viewModel.audioManager.hasRecorded ? Color.green : Color.gray.opacity(0.2)))
                                    .frame(width: 70, height: 70)

                                if viewModel.audioManager.isMixing {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Image(systemName: viewModel.audioManager.isRecording ? "stop.fill" : (viewModel.audioManager.hasRecorded ? "checkmark" : "mic.fill"))
                                        .font(.title)
                                        .foregroundColor(.white)
                                }
                            }
                        }
                        .disabled(!viewModel.audioManager.isAuthorized || viewModel.audioManager.isMixing || viewModel.audioManager.hasRecorded)

                        Text(viewModel.audioManager.isMixing ? "BGM 합성 중..." : (viewModel.audioManager.isRecording ? "녹음 중..." : (viewModel.audioManager.hasRecorded ? "녹음 완료" : "버튼을 눌러 다짐 알람 녹음")))
                            .font(.caption)
                            .foregroundColor(.gray)

                        if viewModel.audioManager.hasRecorded {
                            HStack(spacing: 16) {
                                Button(action: {
                                    viewModel.audioManager.togglePlayback()
                                }) {
                                    Label(
                                        viewModel.audioManager.isPlaying ? "정지" : "미리듣기",
                                        systemImage: viewModel.audioManager.isPlaying ? "stop.circle.fill" : "play.circle.fill"
                                    )
                                    .font(.subheadline)
                                    .foregroundColor(.blue)
                                }

                                Button(action: {
                                    viewModel.audioManager.resetRecording()
                                }) {
                                    Label("재녹음", systemImage: "arrow.counterclockwise.circle.fill")
                                        .font(.subheadline)
                                        .foregroundColor(.orange)
                                }
                            }
                            .transition(.opacity)
                        }
                    }
                    .animation(.easeInOut, value: viewModel.audioManager.hasRecorded)
                    .padding(.vertical, 10)

                    Button(action: {
                        Task {
                            await viewModel.scheduleAlarm()
                        }
                    }) {
                        Text("알람 맞추기")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(viewModel.isAuthorized ? Color.blue : Color.gray)
                            .cornerRadius(12)
                    }
                    .disabled(!viewModel.isAuthorized || !viewModel.audioManager.hasRecorded)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
                .padding(.top, 20)
            }
            .navigationTitle("알람 설정")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - 예약 알람 탭
struct AlarmListTab: View {
    var viewModel: AlarmViewModel

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.scheduledGroups.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "alarm")
                            .font(.system(size: 48))
                            .foregroundColor(.gray.opacity(0.4))
                        Text("예약된 알람이 없습니다.")
                            .foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(viewModel.scheduledGroups) { group in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("기상 알람")
                                        .font(.subheadline)

<<<<<<< Updated upstream
                                    Text(String(format: "%02d:%02d", group.hour, group.minute))
                                        .font(.title2)
                                        .fontWeight(.bold)
                                        .foregroundColor(.blue)

                                    Text(group.sortedWeekdays.map { $0.label }.joined(separator: " "))
                                        .font(.caption)
                                        .foregroundColor(.gray)
=======
//                                    if case .relative(let relativeSchedule) = alarm.schedule {
//                                        Text(String(format: "%02d:%02d", relativeSchedule.time.hour, relativeSchedule.time.minute))
                                    if case .fixed(let targetDate) = alarm.schedule {
                                        Text(targetDate.formatted(date: .abbreviated, time: .shortened))
                                            .font(.title2)
                                            .fontWeight(.bold)
                                            .foregroundColor(.blue)
                                    } else {
                                        Text("시간 정보 없음")
                                            .font(.title2)
                                            .foregroundColor(.gray)
                                    }
>>>>>>> Stashed changes
                                }

                                Spacer()

                                Button(action: {
                                    viewModel.deleteAlarmGroup(groupID: group.groupID)
                                }) {
                                    Image(systemName: "trash.fill")
                                        .foregroundColor(.red)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 8)
                        }
                    }
                    .listStyle(.inset)
                }
            }
            .navigationTitle("예약 알람")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                viewModel.fetchAlarms()
            }
        }
    }
}

#Preview {
    AlarmSettingView()
}
