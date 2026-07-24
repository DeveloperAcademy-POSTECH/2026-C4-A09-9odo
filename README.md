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

---

## TodoViewModel 사용법

`TodoViewModel`은 SwiftData 기반의 투두 CRUD를 담당합니다.  
뷰에서 직접 ModelContext를 다루지 않고, 이 ViewModel을 통해서만 데이터를 조작합니다.

---

### 초기화

SwiftUI 환경에서 `ModelContext`를 주입받아 초기화합니다.  
`@State`로 선언한 뒤 `.onAppear`에서 생성하세요.

```swift
struct TodoView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: TodoViewModel?

    var body: some View {
        List {
            ForEach(viewModel?.todosForSelectedDate ?? []) { todo in
                Text(todo.title)
            }
        }
        .onAppear {
            viewModel = TodoViewModel(modelContext: modelContext)
        }
    }
}
```

> **주의:** `_odoApp.swift`에 `.modelContainer(for: TodoItem.self)`가 반드시 선언되어 있어야 합니다.

---

### 날짜별 목록 조회

`selectedDate`를 기준으로 자동 필터링됩니다.

```swift
// 선택된 날짜의 전체 투두 (order 순 정렬)
viewModel?.todosForSelectedDate

// 완료된 투두만
viewModel?.completedTodos

// 미완료 투두만
viewModel?.incompleteTodos
```

날짜를 변경하면 위 세 가지 목록이 자동으로 갱신됩니다.

```swift
viewModel?.selectedDate = Date() // 오늘로 변경
```

---

### 투두 추가

```swift
viewModel?.addTodo(title: "운동하기", date: viewModel?.selectedDate ?? Date())
```

같은 날짜 내에서 가장 마지막 순서로 추가됩니다.

---

### 제목 수정

```swift
viewModel?.updateTitle(todo: item, newTitle: "수정된 제목")
```

---

### 삭제

```swift
viewModel?.deleteTodo(todo: item)
```

---

### 완료 처리

```swift
// 일반 완료
viewModel?.complete(todo: item)

// 알람 해제 시 — 녹음 파일과 함께 완료 처리
viewModel?.complete(todo: item, recordingFileName: "mission_record_xxx.m4a")
```

`recordingFileName`은 알람 해제 미션을 통해 완료된 경우에만 전달합니다.

---

### 순서 재정렬

드래그&드롭으로 순서가 바뀐 뒤 호출합니다.

```swift
viewModel?.reorder(todos: reorderedList)
```

내부적으로 각 항목의 `order` 인덱스를 갱신하고 저장합니다.
