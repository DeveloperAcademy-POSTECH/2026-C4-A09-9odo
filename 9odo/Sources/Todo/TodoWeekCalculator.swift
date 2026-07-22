//
//  TodoWeekCalculator.swift
//  9odo
//

import Foundation

enum TodoWeekCalculator {
    static func startOfWeek(
        containing date: Date,
        calendar: Calendar = .current
    ) -> Date {
        let startOfDay = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: startOfDay)
        let daysFromMonday = (weekday + 5) % 7

        return calendar.date(
            byAdding: .day,
            value: -daysFromMonday,
            to: startOfDay
        ) ?? startOfDay
    }

    static func weekDates(
        containing date: Date,
        calendar: Calendar = .current
    ) -> [Date] {
        let startOfWeek = startOfWeek(
            containing: date,
            calendar: calendar
        )

        return (0..<7).compactMap { offset in
            calendar.date(
                byAdding: .day,
                value: offset,
                to: startOfWeek
            )
        }
    }

    static func weekOfMonth(
        containing date: Date,
        calendar: Calendar = .current
    ) -> Int {
        var firstDayComponents = calendar.dateComponents(
            [.year, .month],
            from: date
        )
        firstDayComponents.day = 1

        guard let firstDayOfMonth = calendar.date(from: firstDayComponents) else {
            return 1
        }

        let firstWeekStart = startOfWeek(
            containing: firstDayOfMonth,
            calendar: calendar
        )
        let selectedWeekStart = startOfWeek(
            containing: date,
            calendar: calendar
        )
        let daysFromFirstWeek = calendar.dateComponents(
            [.day],
            from: firstWeekStart,
            to: selectedWeekStart
        ).day ?? 0

        return max((daysFromFirstWeek / 7) + 1, 1)
    }
}
