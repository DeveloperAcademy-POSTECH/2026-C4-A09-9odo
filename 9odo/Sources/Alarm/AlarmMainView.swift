//
//  AlarmMainView.swift
//  9odo
//
//  Created by 김나영 on 7/12/26.
//


import SwiftUI
import AlarmKit

struct AlarmMainView: View {
    @State private var viewModel = AlarmViewModel()
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                
                // MARK: - 상단: 알람 세팅 (TimePicker)
                VStack(spacing: 15) {
                    DatePicker("기상 시간", selection: $viewModel.wakeUpTime, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .frame(height: 200)
                    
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
                    .disabled(!viewModel.isAuthorized)
                    .padding(.horizontal, 20)
                }
                .padding(.top, 20)
                
                Divider()
                    .padding(.vertical, 10)
                
                // MARK: - 하단: 설정된 알람 리스트
                VStack(alignment: .leading) {
                    Text("예약된 알람")
                        .font(.headline)
                        .padding(.horizontal, 20)
                    
                    if viewModel.scheduledAlarms.isEmpty {
                        Text("설정된 알람이 없습니다.")
                            .foregroundColor(.gray)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 30)
                    } else {
                        List {
                            ForEach(viewModel.scheduledAlarms, id: \.id) { alarm in
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text("기상 알람")
                                            .font(.subheadline)
                                        
                                        if case .relative(let relativeSchedule) = alarm.schedule {
                                            // 항상 두 자리 숫자로 보이게
                                            Text(String(format: "%02d:%02d", relativeSchedule.time.hour, relativeSchedule.time.minute))
                                                .font(.title2)
                                                .fontWeight(.bold)
                                                .foregroundColor(.blue)
                                        } else {
                                            Text("시간 정보 없음")
                                                .font(.title2)
                                                .foregroundColor(.gray)
                                        }
                                    }
                                    
                                    Spacer()
                                    
                                    Button(action: {
                                        viewModel.deleteAlarm(id: alarm.id)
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
                Spacer()
            }
            .navigationTitle("9odo 알람 세팅")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                Task {
                    await viewModel.requestAuthorization()
                    viewModel.fetchAlarms()
                }
            }
        }
    }
}

#Preview {
    AlarmMainView()
}
