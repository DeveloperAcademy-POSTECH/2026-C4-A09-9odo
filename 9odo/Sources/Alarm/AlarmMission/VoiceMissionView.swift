//
//  VoiceMissionView.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//

import SwiftUI
import AlarmKit

struct VoiceMissionView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: VoiceMissionViewModel
    var onComplete: (() -> Void)?

    init(alarmID: String?, onComplete: (() -> Void)? = nil) {
        _viewModel = State(initialValue: VoiceMissionViewModel(alarmID: alarmID))
        self.onComplete = onComplete
    }

    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()

            if viewModel.isMissionCompleted {
                successView
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            } else {
                recordingView
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: viewModel.isMissionCompleted)
        .onChange(of: viewModel.speechManager.recognizedText) { _, newValue in
            viewModel.checkMissionSuccess(recognizedText: newValue)
        }
    }

    // MARK: - 녹음 화면

    private var recordingView: some View {
        VStack(alignment: .leading, spacing: 0) {

            // 제목
            Text("설정한 할 일을\n따라 읽어보세요")
                .font(.title2)
                .fontWeight(.bold)
                .padding(.top, 64)
                .padding(.horizontal, 28)

            Spacer()

            // 파형 + 미션 문구
            VStack(alignment: .leading, spacing: 32) {
                MissionWaveformView(
                    levels: viewModel.speechManager.audioLevels,
                    isRecording: viewModel.speechManager.isRecording
                )
                .frame(height: 64)
                .padding(.horizontal, 28)

                Text(viewModel.targetMissionText)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 28)
            }

            Spacer()

            // 마이크 버튼
            Button(action: { viewModel.toggleRecording() }) {
                ZStack {
                    // 바깥 링 (펄스)
                    Circle()
                        .fill(Color.blue.opacity(0.12))
                        .frame(width: 100, height: 100)
                    // 흰 원
                    Circle()
                        .fill(.white)
                        .frame(width: 72, height: 72)
                        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
                    // 아이콘
                    Image(systemName: viewModel.speechManager.isRecording ? "stop.fill" : "mic.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 72)
        }
    }

    // MARK: - 성공 화면

    private var successView: some View {
        VStack(spacing: 0) {
            Spacer()

            // 체크 아이콘 (두 겹 링)
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.10))
                    .frame(width: 180, height: 180)
                Circle()
                    .fill(Color.blue.opacity(0.18))
                    .frame(width: 130, height: 130)
                Circle()
                    .fill(Color.blue.opacity(0.25))
                    .frame(width: 92, height: 92)
                Image(systemName: "checkmark")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(.blue)
            }
            .padding(.bottom, 32)

            Text("알람이 해제 되었습니다!")
                .font(.title3)
                .fontWeight(.bold)

            Spacer()

            // 확인 버튼
            Button(action: {
                onComplete?()
                dismiss()
            }) {
                Text("확인")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue, in: RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 48)
        }
    }
}

// MARK: - 미션 파형 뷰 (왼쪽 채워진 바 + 오른쪽 점선)

private struct MissionWaveformView: View {
    let levels: [Float]
    let isRecording: Bool
    private let totalBars = 40

    var body: some View {
        GeometryReader { geo in
            let barWidth = (geo.size.width - CGFloat(totalBars - 1) * 3) / CGFloat(totalBars)

            HStack(alignment: .center, spacing: 3) {
                ForEach(0..<totalBars, id: \.self) { i in
                    if i < levels.count {
                        // 실제 레벨 바
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.blue)
                            .frame(width: barWidth, height: max(4, CGFloat(levels[i]) * geo.size.height))
                            .animation(.easeOut(duration: 0.08), value: levels[i])
                    } else {
                        // 점선 (빈 자리)
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Color(.systemGray4))
                            .frame(width: barWidth, height: 2)
                    }
                }
            }
        }
    }
}
