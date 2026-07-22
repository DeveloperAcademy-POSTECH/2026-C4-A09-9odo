//
//  WeekDateStripComponent.swift
//  9odo
//
//  Created by Day Chae on 7/21/26.
//

import SwiftUI

struct WeekDateStripComponent: View {
    let selectedDate: Date
    let onSelect: (Date) -> Void

    private let calendar = Calendar.current
    private static let weekdaySymbols = [
        "일",
        "월",
        "화",
        "수",
        "목",
        "금",
        "토"
    ]

    private var weekDates: [Date] {
        TodoWeekCalculator.weekDates(
            containing: selectedDate,
            calendar: calendar
        )
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(weekDates, id: \.self) { date in
                dateCell(date)
            }
        }
        .frame(height: 96)
    }

    private func dateCell(_ date: Date) -> some View {
        let day = calendar.component(.day, from: date)
        let weekday = calendar.component(.weekday, from: date)

        return DateCellComponent(
            day: day,
            weekday: Self.weekdaySymbols[weekday - 1],
            isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
            isSunday: weekday == 1
        ) {
            onSelect(date)
        }
    }
}

#Preview {
    let date = Calendar.current.date(
        from: DateComponents(year: 2026, month: 7, day: 23)
    ) ?? .now

    WeekDateStripComponent(
        selectedDate: date,
        onSelect: { _ in }
    )
    .padding()
}
