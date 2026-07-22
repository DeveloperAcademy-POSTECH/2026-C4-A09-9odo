//
//  TodoHeaderComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct TodoHeaderComponent: View {
    let date: Date

    private let calendar = Calendar.current
    private static let weekdaySymbols = [
        "Sun",
        "Mon",
        "Tue",
        "Wed",
        "Thu",
        "Fri",
        "Sat"
    ]

    private var weekday: String {
        let weekdayIndex = calendar.component(.weekday, from: date) - 1
        return Self.weekdaySymbols[weekdayIndex]
    }

    private var year: Int {
        calendar.component(.year, from: date)
    }

    private var month: Int {
        calendar.component(.month, from: date)
    }

    var body: some View {
        HStack(alignment: .top) {
            Text(weekday)
                .font(.system(size: 56, weight: .bold))
                .tracking(0.4)
                .foregroundStyle(TodoViewColor.primaryText)
                .lineLimit(1)
                .frame(height: 67, alignment: .center)

            Spacer()

            VStack(alignment: .trailing, spacing: 0) {
                Text(verbatim: "\(year)")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(TodoViewColor.secondaryText)
                    .lineLimit(1)
                    .frame(height: 28, alignment: .center)

                Text("\(month)월")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(TodoViewColor.lightText)
                    .lineLimit(1)
                    .frame(height: 28, alignment: .center)
            }
        }
    }
}

#Preview {
    TodoHeaderComponent(
        date: .now
    )
    .padding()
}
