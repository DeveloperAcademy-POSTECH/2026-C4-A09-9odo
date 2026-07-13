//
//  TodoLine.swift
//  TodoTest
//
//  Created by Day Chae on 7/8/26.
//

import SwiftUI

struct TodoLineView: View {
    let todo: TodoModel
    let onTitleChange: (TodoModel.ID, String) -> Void
    let onToggle: (TodoModel.ID) -> Void
    let onAction: (TodoModel.ID) -> Void
    let onCancelRecording: (TodoModel.ID) -> Void
    let onFinishRecording: (TodoModel.ID) -> Void

    var body: some View {
        if todo.isRecording {
            recordingControls
        } else {
            editableTodoLine
        }
    }

    private var editableTodoLine: some View {
        HStack(spacing: 16) {
            Button {
                onToggle(todo.id)
            } label: {
                checkbox
            }
            .buttonStyle(.plain)
            .accessibilityLabel(todo.isCompleted ? "완료됨" : "미완료")

            TextField(
                "",
                text: Binding(
                    get: { todo.title },
                    set: { onTitleChange(todo.id, $0) }
                )
            )
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(TodoLineColor.text)
            .lineLimit(1)
            .textFieldStyle(.plain)
            .submitLabel(.done)
            .frame(maxWidth: .infinity)
            .overlay(alignment: .bottom) {
                if todo.title.isEmpty {
                    Rectangle()
                        .fill(TodoLineColor.borderBlue)
                        .frame(height: 3)
                }
            }

            Button {
                onAction(todo.id)
            } label: {
                actionButton
            }
            .buttonStyle(.plain)
            .accessibilityLabel(todo.isRecorded ? "재생" : "마이크")
            .accessibilityAddTraits(.isButton)
        }
        .padding(.horizontal, 16)
        .frame(height: 53)
        .background(TodoLineColor.background)
    }

    private var recordingControls: some View {
        HStack(spacing: 12) {
            Button {
                onCancelRecording(todo.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(TodoLineColor.actionBlue)
                    .frame(width: 47, height: 47)
                    .background(Circle().fill(TodoLineColor.background))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("녹음 취소")

            WaveformView(color: TodoLineColor.actionBlue)
                .frame(maxWidth: .infinity)
                .frame(height: 36)

            Text(formattedDuration(todo.recordingDuration))
                .font(.system(size: 17, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(TodoLineColor.background)

            Button {
                onFinishRecording(todo.id)
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(TodoLineColor.actionBlue)
                    .frame(width: 47, height: 47)
                    .background(Circle().fill(TodoLineColor.background))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("녹음 저장")
        }
        .padding(.horizontal, 8)
        .frame(height: 60)
        .background(
            Capsule()
                .fill(TodoLineColor.lightBlue)
        )
        .padding(.horizontal, 11)
    }

    private var checkbox: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(todo.isCompleted ? TodoLineColor.lightBlue : TodoLineColor.background)
            .stroke(TodoLineColor.borderBlue, lineWidth: 3)
            .frame(width: 30, height: 30)
            .overlay {
                if todo.isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(TodoLineColor.background)
                }
            }
            .contentShape(Rectangle())
    }

    private var actionButton: some View {
        ZStack {
            Circle()
                .fill(TodoLineColor.lightBlue)

            if todo.isRecorded {
                Circle()
                    .stroke(TodoLineColor.actionBlue, lineWidth: 3)
            }

            Image(systemName: todo.isRecorded ? "play.fill" : "mic.fill")
                .font(.system(size: todo.isRecorded ? 15 : 18, weight: .regular))
                .foregroundStyle(TodoLineColor.actionBlue)
                .offset(x: todo.isRecorded ? 1 : 0)
        }
        .frame(width: 35, height: 35)
        .contentShape(Circle())
    }

    private func formattedDuration(_ duration: TimeInterval) -> String {
        let seconds = max(0, Int(duration.rounded(.down)))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}

private struct WaveformView: View {
    let color: Color

    private let barHeights: [CGFloat] = [
        8, 18, 23, 28, 34, 26, 30, 36, 22, 16,
        20, 29, 32, 36, 25, 30, 34, 21, 14, 18,
        24, 28, 19, 15, 18, 26, 32, 17, 21, 26,
        18, 30, 36, 27, 16
    ]

    var body: some View {
        HStack(alignment: .center, spacing: 5) {
            ForEach(barHeights.indices, id: \.self) { index in
                Capsule()
                    .fill(color)
                    .frame(width: 5, height: barHeights[index])
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipped()
    }
}

private enum TodoLineColor {
    static let lightBlue = Color(red: 0.8, green: 0.882, blue: 1.0)
    static let text = Color(red: 0.067, green: 0.067, blue: 0.067)
    static let actionBlue = Color(red: 0.047, green: 0.443, blue: 1.0)
    static let borderBlue = Color(red: 0.4, green: 0.651, blue: 1.0)
    static let background = Color.white
}

#Preview(traits: .sizeThatFitsLayout) {
    VStack(spacing: 16) {
        TodoLineView(
            todo: TodoModel(title: "난 내일 밥을 먹을 것이야.", isCompleted: false, isRecorded: false),
            onTitleChange: { _, _ in },
            onToggle: { _ in },
            onAction: { _ in },
            onCancelRecording: { _ in },
            onFinishRecording: { _ in }
        )

        TodoLineView(
            todo: TodoModel(title: "", isRecording: true, recordingDuration: 6),
            onTitleChange: { _, _ in },
            onToggle: { _ in },
            onAction: { _ in },
            onCancelRecording: { _ in },
            onFinishRecording: { _ in }
        )
    }
}
