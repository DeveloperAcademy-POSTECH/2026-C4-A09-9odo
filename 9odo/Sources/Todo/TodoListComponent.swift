//
//  TodoListComponent.swift
//  TodoTest
//
//  Created by Day Chae on 7/8/26.
//

import SwiftUI

struct TodoListComponent: View {
    var viewModel: TodoViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 48) {
            header
            todoList
            Spacer(minLength: 0)
        }
        .padding(.top, 61)
        .background(TodoListColor.background)
    }

    private var header: some View {
        HStack(alignment: .center) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("할 일")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(TodoListColor.text)

                Text("\(viewModel.todos.count)")
                    .font(.system(size: 27, weight: .bold))
                    .foregroundStyle(TodoListColor.actionBlue)
            }

            Spacer()

            Button {
                viewModel.addTodo()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 32, weight: .regular))
                    .foregroundStyle(TodoListColor.background)
                    .frame(width: 79, height: 50)
                    .background(
                        Capsule()
                            .fill(TodoListColor.actionBlue)
                    )
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("할 일 추가")
        }
        .padding(.horizontal, 16)
    }

    private var todoList: some View {
        VStack(spacing: 24) {
            ForEach(viewModel.todos) { todo in
                TodoLineView(
                    todo: todo,
                    onTitleChange: viewModel.updateTodoTitle(id:title:),
                    onToggle: viewModel.toggleTodo(id:),
                    onAction: viewModel.performAction(id:),
                    onCancelRecording: viewModel.cancelRecording(id:),
                    onFinishRecording: viewModel.finishRecording(id:)
                )
            }
        }
    }
}

private enum TodoListColor {
    static let text = Color(red: 0.067, green: 0.067, blue: 0.067)
    static let actionBlue = Color(red: 0.047, green: 0.443, blue: 1.0)
    static let background = Color.white
}

#Preview {
    TodoListComponent(viewModel: TodoViewModel())
}
