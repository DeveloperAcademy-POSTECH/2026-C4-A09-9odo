//
//  DateCellComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct DateCellComponent: View {
    let day: Int
    let weekday: String
    let isSelected: Bool
    let isSunday: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 10) {
                Text("\(day)")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(textColor)
                    .frame(height: 34)

                Text(weekday)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(textColor)
                    .frame(height: 22)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 96)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        isSelected
                            ? TodoViewColor.selectedDateBackground
                            : TodoViewColor.background
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(day)일 \(weekday)요일")
    }

    private var textColor: Color {
        if isSunday {
            return TodoViewColor.sunday
        }

        if isSelected {
            return TodoViewColor.primaryText
        }

        return TodoViewColor.lightText
    }
}

#Preview {
    HStack(spacing: 0) {
        DateCellComponent(
            day: 8,
            weekday: "수",
            isSelected: true,
            isSunday: false,
            onSelect: {}
        )

        DateCellComponent(
            day: 13,
            weekday: "일",
            isSelected: false,
            isSunday: true,
            onSelect: {}
        )
    }
    .padding()
}
