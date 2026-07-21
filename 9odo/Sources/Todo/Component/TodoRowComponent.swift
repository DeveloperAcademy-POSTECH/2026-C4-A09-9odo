//
//  TodoRowComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct TodoRowComponent: View {
    let todo: TodoItem

    var body: some View {
        if todo.isCompleted {
            completedRow
        } else {
            incompleteRow
        }
    }

    private var incompleteRow: some View {
        Text(todo.title)
            .font(.system(size: 16, weight: .regular))
            .tracking(-0.31)
            .foregroundStyle(TodoViewColor.primaryText)
            .lineSpacing(5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
            .draggable(todo.id.uuidString) {
                Text(todo.title)
                    .font(.system(size: 16, weight: .regular))
                    .tracking(-0.31)
                    .foregroundStyle(TodoViewColor.primaryText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(TodoViewColor.background)
                    )
            }
            .overlay(alignment: .bottom) {
                separator
            }
    }

    private var completedRow: some View {
        Text(todo.title)
            .font(.system(size: 16, weight: .regular))
            .tracking(-0.31)
            .foregroundStyle(TodoViewColor.completedText)
            .strikethrough()
            .lineSpacing(5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
            .overlay(alignment: .bottom) {
                separator
            }
    }

    private var separator: some View {
        Rectangle()
            .fill(TodoViewColor.separator)
            .frame(height: 1)
    }
}

#Preview {
    let incompleteTodo = TodoItem(
        title: "난 내일 밥을 먹을 것이야.",
        date: .now,
        order: 0
    )
    let completedTodo = TodoItem(
        title: "완료된 할 일이에요.",
        date: .now,
        order: 1
    )
    completedTodo.isCompleted = true

    return VStack(spacing: 0) {
        TodoRowComponent(todo: incompleteTodo)
        TodoRowComponent(todo: completedTodo)
    }
    .padding()
}
