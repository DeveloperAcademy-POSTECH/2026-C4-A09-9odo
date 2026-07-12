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
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 40) {
                Text("기상 미션")
                    .font(.title3)
                    .foregroundColor(.gray)
                
                // 제시어 보여주기
                Text(viewModel.targetMissionText)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                // 내 음성 인식 결과 (실시간 표시)
                Text(viewModel.speechManager.recognizedText.isEmpty ? "마이크를 누르고 위 문장을 읽어주세요." : viewModel.speechManager.recognizedText)
                    .font(.headline)
                    .foregroundColor(viewModel.isMissionCompleted ? .green : .blue)
                    .padding()
                    .frame(minHeight: 80)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)
                
                // 마이크 버튼
                Button(action: {
                    if viewModel.speechManager.isRecording {
                        viewModel.speechManager.stopTranscribing()
                    } else {
                        viewModel.speechManager.startTranscribing()
                    }
                }) {
                    Image(systemName: viewModel.speechManager.isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.white)
                        .padding(40)
                        .background(Circle().fill(viewModel.speechManager.isRecording ? Color.red : Color.blue))
                        .shadow(color: (viewModel.speechManager.isRecording ? Color.red : Color.blue).opacity(0.5), radius: 20)
                }
                .disabled(!viewModel.speechManager.isAuthorized)
            }
        }
        // 텍스트가 바뀔 때마다 뷰모델에게 정답 검사 요청
        .onChange(of: viewModel.speechManager.recognizedText) { oldValue, newValue in
            viewModel.checkMissionSuccess(recognizedText: newValue)
        }
        // 뷰모델이 미션 완료라고 판단하면 화면 닫기 처리
        .onChange(of: viewModel.isMissionCompleted) { oldValue, newValue in
            if newValue {
                onComplete?()
                dismiss()
            }
        }
    }
}
