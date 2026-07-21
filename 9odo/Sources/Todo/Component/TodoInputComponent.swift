//
//  TodoInputComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct TodoInputComponent: View {
    @Binding var title: String

    let focus: FocusState<Bool>.Binding
    let onSubmit: () -> Void

    var body: some View {
        TextField("", text: $title)
            .font(.system(size: 22, weight: .regular))
            .foregroundStyle(TodoViewColor.primaryText)
            .submitLabel(.done)
            .focused(focus)
            .onSubmit(onSubmit)
            .padding(.bottom, 12)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(TodoViewColor.actionBlue)
                    .frame(height: 3)
            }
    }
}

private struct TodoInputComponentPreview: View {
    @State private var title = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TodoInputComponent(
            title: $title,
            focus: $isFocused,
            onSubmit: {}
        )
        .padding()
    }
}

#Preview {
    TodoInputComponentPreview()
}
