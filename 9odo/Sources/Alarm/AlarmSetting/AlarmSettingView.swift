//
//  AlarmSettingView.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//

import SwiftUI
import AlarmKit

struct AlarmSettingView: View {
    var alarmVM: AlarmViewModel
    let selectedTodo: TodoItem
    let onAlarmSet: (Date, UUID) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var step = 1

    // MARK: - Body

    var body: some View {
        Group {
            switch step {
            case 1:
                Step1View(
                    alarmVM: alarmVM,
                    selectedTodo: selectedTodo,
                    onNext: { step = 2 }
                )
            case 2:
                Step2View(
                    alarmVM: alarmVM,
                    selectedTodo: selectedTodo,
                    onNext: { step = 3 }
                )
            default:
                Step3View(
                    alarmVM: alarmVM,
                    selectedTodo: selectedTodo,
                    onAlarmSet: onAlarmSet,
                    dismiss: dismiss
                )
            }
        }
        .navigationTitle("알람 설정")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .onAppear {
            // 이전 녹음 상태 초기화 (할 일 교체 등으로 재진입 시)
            alarmVM.audioManager.resetRecording()
            step = 1
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    if step > 1 { step -= 1 } else { dismiss() }
                } label: {
                    Image(systemName: "chevron.left")
                        .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - 공통 헤더 (배지 + 진행 표시)

private struct StepHeader: View {
    let selectedTodo: TodoItem
    let step: Int
    let total = 3

    var body: some View {
        VStack(spacing: 12) {
            // 진행 dot
            HStack(spacing: 6) {
                ForEach(1...total, id: \.self) { i in
                    Capsule()
                        .fill(i <= step ? Color.blue : Color(.systemGray4))
                        .frame(width: i == step ? 22 : 8, height: 8)
                        .animation(.spring(response: 0.35), value: step)
                }
            }

            // 선택한 할 일 배지
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("선택한 할 일")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(selectedTodo.title)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                        .lineLimit(1)
                }
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 16)
        }
        .padding(.top, 14)
        .padding(.bottom, 6)
    }
}

// MARK: - Step 1: 시간 설정

private struct Step1View: View {
    var alarmVM: AlarmViewModel
    let selectedTodo: TodoItem
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            StepHeader(selectedTodo: selectedTodo, step: 1)
            Divider()

            ScrollView {
                VStack(spacing: 28) {
                    VStack(spacing: 6) {
                        Text("1/3")
                            .font(.caption).foregroundColor(.secondary)
                        Text("알람 시간을 설정해주세요.")
                            .font(.title2).fontWeight(.bold)
                    }
                    .padding(.top, 28)

                    DatePicker(
                        "기상 시간",
                        selection: Binding(
                            get: { alarmVM.wakeUpTime },
                            set: { alarmVM.wakeUpTime = $0 }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(height: 200)
                }
                .padding(.horizontal, 24)
            }

            Divider()
            NextButton(label: "다음", action: onNext)
        }
    }
}

// MARK: - Step 2: 음악 선택

private struct Step2View: View {
    var alarmVM: AlarmViewModel
    let selectedTodo: TodoItem
    let onNext: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            StepHeader(selectedTodo: selectedTodo, step: 2)
            Divider()

            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 6) {
                        Text("2/3")
                            .font(.caption).foregroundColor(.secondary)
                        Text("알람에 사용할 음악을 선택해주세요.")
                            .font(.title2).fontWeight(.bold)
                    }
                    .padding(.top, 28)

                    VStack(spacing: 0) {
                        ForEach(BGMTrack.allTracks) { track in
                            MusicRow(
                                track: track,
                                isSelected: alarmVM.audioManager.selectedBGM == track,
                                isPreviewing: alarmVM.audioManager.previewingBGM == track,
                                onSelect: { alarmVM.audioManager.selectBGM(track) },
                                onPreview: { alarmVM.audioManager.toggleBGMPreview(track) }
                            )
                            if track.id != BGMTrack.allTracks.last?.id {
                                Divider().padding(.leading, 48)
                            }
                        }
                    }
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }

            Divider()
            NextButton(label: "다음", action: onNext)
        }
    }
}

private struct MusicRow: View {
    let track: BGMTrack
    let isSelected: Bool
    let isPreviewing: Bool
    let onSelect: () -> Void
    let onPreview: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Button(action: onSelect) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.title3)
                    .foregroundColor(isSelected ? .blue : .secondary)
            }
            Text(track.name)
                .font(.body)
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onPreview) {
                Image(systemName: isPreviewing ? "stop.circle.fill" : "play.circle")
                    .font(.title3)
                    .foregroundColor(isPreviewing ? .red : .blue)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
        .onTapGesture { onSelect() }
    }
}

// MARK: - Step 3: 다짐 녹음 (그라데이션)

private struct Step3View: View {
    var alarmVM: AlarmViewModel
    let selectedTodo: TodoItem
    let onAlarmSet: (Date, UUID) -> Void
    let dismiss: DismissAction

    var body: some View {
        ZStack(alignment: .bottom) {
            // 배경 그라데이션
            LinearGradient(
                stops: [
                    .init(color: Color(.systemBackground), location: 0.0),
                    .init(color: Color(.systemBackground), location: 0.38),
                    .init(color: Color(red: 0x23/255.0, green: 0x7C/255.0, blue: 0xF4/255.0), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                // 상단: 헤더
                StepHeader(selectedTodo: selectedTodo, step: 3)

                VStack(alignment: .leading, spacing: 10) {
                    Text("3/3")
                        .font(.caption).foregroundColor(.secondary)
                    Text("어디서, 무엇을, 어떻게,\n언제까지 할지 생각하며 말해보세요.")
                        .font(.title2).fontWeight(.bold)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("계획을 구체적으로 만들수록 시작하기 쉬워집니다.")
                        .font(.subheadline).foregroundColor(.secondary)
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)

                // 파란 영역: STT 텍스트 + 파형 + 마이크 버튼
                Spacer()

                VStack(spacing: 20) {
                    // STT 텍스트 (녹음 중 실시간 표시 — 전체 누적)
                    if alarmVM.audioManager.isRecording || !alarmVM.audioManager.recognizedText.isEmpty {
                        ScrollViewReader { proxy in
                            ScrollView(showsIndicators: false) {
                                Text(
                                    alarmVM.audioManager.recognizedText.isEmpty
                                        ? "말씀해주세요..."
                                        : alarmVM.audioManager.recognizedText
                                )
                                .font(.body)
                                .fontWeight(.medium)
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                                .id("sttBottom")
                            }
                            .frame(maxHeight: 100)
                            .onChange(of: alarmVM.audioManager.recognizedText) {
                                withAnimation { proxy.scrollTo("sttBottom", anchor: .bottom) }
                            }
                        }
                        .transition(.opacity)
                    }

                    // 파형 (녹음 중)
                    if alarmVM.audioManager.isRecording {
                        WaveformView(levels: alarmVM.audioManager.audioLevels)
                            .frame(height: 48)
                            .padding(.horizontal, 24)
                            .transition(.opacity)
                    }

                    // 믹싱 중 스피너
                    if alarmVM.audioManager.isMixing {
                        ProgressView().tint(.white).scaleEffect(1.3)
                    }

                    // 녹음 완료 후 재생/재녹음
                    if alarmVM.audioManager.hasRecorded {
                        HStack(spacing: 24) {
                            Button(action: { alarmVM.audioManager.togglePlayback() }) {
                                Label(
                                    alarmVM.audioManager.isPlaying ? "정지" : "미리듣기",
                                    systemImage: alarmVM.audioManager.isPlaying
                                        ? "stop.circle.fill" : "play.circle.fill"
                                )
                                .font(.subheadline)
                                .foregroundColor(.white)
                            }
                            Button(action: { alarmVM.audioManager.resetRecording() }) {
                                Label("재녹음", systemImage: "arrow.counterclockwise.circle.fill")
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.75))
                            }
                        }
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    // 마이크 / 완료 버튼
                    if alarmVM.audioManager.hasRecorded {
                        Button {
                            Task {
                                await alarmVM.scheduleAlarm(todoTitle: selectedTodo.title) { groupID, fireDate in
                                    onAlarmSet(fireDate, groupID)
                                    dismiss()
                                }
                            }
                        } label: {
                            ZStack {
                                Circle().fill(Color.green)
                                    .frame(width: 76, height: 76)
                                    .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
                                Image(systemName: "checkmark")
                                    .font(.title).fontWeight(.semibold)
                                    .foregroundColor(.white)
                            }
                        }
                        .transition(.scale.combined(with: .opacity))
                    } else {
                        Button(action: { alarmVM.audioManager.toggleRecording() }) {
                            ZStack {
                                Circle().fill(.white)
                                    .frame(width: 76, height: 76)
                                    .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
                                if alarmVM.audioManager.isMixing {
                                    ProgressView().tint(.blue)
                                } else {
                                    Image(systemName: alarmVM.audioManager.isRecording ? "stop.fill" : "mic.fill")
                                        .font(.title)
                                        .foregroundColor(
                                            alarmVM.audioManager.isRecording
                                                ? .red
                                                : Color(red: 0x23/255.0, green: 0x7C/255.0, blue: 0xF4/255.0)
                                        )
                                }
                            }
                        }
                        .disabled(!alarmVM.audioManager.isAuthorized || alarmVM.audioManager.isMixing)
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.easeInOut(duration: 0.25), value: alarmVM.audioManager.hasRecorded)
                .animation(.easeInOut(duration: 0.2), value: alarmVM.audioManager.isRecording)
                .animation(.easeInOut(duration: 0.15), value: alarmVM.audioManager.recognizedText)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 64)
            }
        }
    }
}

// MARK: - 파형 시각화

private struct WaveformView: View {
    let levels: [Float]

    var body: some View {
        GeometryReader { geo in
            HStack(alignment: .center, spacing: 3) {
                // 50개 슬롯 고정 (빈 자리는 최소 높이)
                ForEach(0..<50, id: \.self) { i in
                    let level: Float = i < levels.count ? levels[i] : 0.04
                    RoundedRectangle(cornerRadius: 2)
                        .fill(.white.opacity(0.85))
                        .frame(
                            width: max(2, (geo.size.width - 49 * 3) / 50),
                            height: max(4, CGFloat(level) * geo.size.height)
                        )
                        .animation(.easeOut(duration: 0.08), value: level)
                }
            }
        }
    }
}

// MARK: - 공통 다음 버튼

private struct NextButton: View {
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue, in: RoundedRectangle(cornerRadius: 14))
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
    }
}
