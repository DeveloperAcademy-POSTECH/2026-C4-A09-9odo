//
//  PriorityTodoDropAreaComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct PriorityTodoDropAreaComponent: View {
    let priorityTodoTitle: String?
    let onDrop: ([String]) -> Bool

    @State private var isDropTargeted = false

    var body: some View {
        Text(
            priorityTodoTitle
                ?? "먼저 시작할 일을 드래그해 주세요."
        )
        .font(.system(size: 17, weight: .semibold))
        .tracking(-0.43)
        .foregroundStyle(
            priorityTodoTitle == nil
                ? TodoViewColor.placeholderText
                : TodoViewColor.primaryText
        )
        .lineLimit(2)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(
                    TodoViewColor.actionBlue.opacity(
                        isDropTargeted ? 0.08 : 0.02
                    )
                )
                .shadow(
                    color: TodoViewColor.actionBlue.opacity(0.25),
                    radius: 16,
                    x: 0,
                    y: 0
                )
        )
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(
                    TodoViewColor.actionBlue,
                    lineWidth: isDropTargeted ? 4 : 3
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(
                    TodoViewColor.actionBlue.opacity(0.25),
                    lineWidth: 16
                )
                .blur(radius: 8)
                .clipShape(
                    RoundedRectangle(cornerRadius: 18)
                )
        }
        .frame(maxWidth: .infinity)
        .frame(height: 109)
        .dropDestination(for: String.self) { todoIDs, _ in
            onDrop(todoIDs)
        } isTargeted: { isTargeted in
            isDropTargeted = isTargeted
        }
    }
}

#Preview {
    PriorityTodoDropAreaComponent(
        priorityTodoTitle: nil,
        onDrop: { _ in false }
    )
    .padding()
}
