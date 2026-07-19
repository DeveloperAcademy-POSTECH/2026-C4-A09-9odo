# 2026-C4-A09-9odo

## 녹음 & BGM 믹싱 플로우 정리 
                              
  ### `AudioRecorderManager.swift` — `startRecording()`
  - `AVAudioRecorder` 로 마이크 녹음 시작
  - `record(forDuration: 15)` — 최대 15초 자동 종료
  - 저장 경로: `Library/Sounds/voice_temp.wav`
                                    
  ---                            
                                                                               
  ### `AudioRecorderManager.swift` — `stopRecording()`                          
  - `audioRecorder.stop()` → `voice_temp.wav` 확정 저장                        
  - `Task.detached` 로 백그라운드에서 `mixer.mix()` 호출                        
                                                                                               
  ---                                                                          
                                                                                               
  ### `AudioMixerManager.swift` — `mix(voiceURL:outputURL:bgmFileName:)`           
  - `Bundle.main.url(forResource: bgmFileName)` → `bgmN_15s.mp3` 로드                          
  - `AVMutableComposition` 타임라인 생성                                                       
    - `bgmTrack` → BGM 0~15초 삽입                                              
    - `voiceTrack` → 목소리 15초 채울 때까지 반복 삽입                                         
  - `AVAssetExportSession.export()` — 하드웨어 가속 합성                           
  - 저장 경로: `Library/Sounds/mission_record_temp.m4a`                                        
                                        
  ---                                                                                          
                                                                                               
  ### `AlarmViewModel.swift` — `scheduleAlarm()`                               
  - `UUID` 생성                                                                                
  - `fileManager.moveItem()` — `mission_record_temp.m4a` → `mission_record_{UUID}.m4a` rename
  - `alarmManager.schedule(sound: .named("mission_record_{UUID}.m4a"))`        
  - AlarmKit이 `Library/Sounds/` 에서 파일을 찾아 알람 시간에 재생
