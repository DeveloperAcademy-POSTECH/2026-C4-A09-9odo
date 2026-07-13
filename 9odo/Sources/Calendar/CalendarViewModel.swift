//
//  CalendarViewModel.swift
//  TodoTest
//
//  Created by Day Chae on 7/13/26.
//

import Foundation
import Observation

@MainActor
@Observable
final class CalendarViewModel {
    var selectedDate: Date {
        didSet {
            displayedMonth = calendar.startOfMonth(for: selectedDate)
        }
    }

    private(set) var displayedMonth: Date

    private let calendar: Calendar
    private let locale: Locale

    init(
        selectedDate: Date = Date(),
        calendar: Calendar = .current,
        locale: Locale = Locale(identifier: "ko_KR")
    ) {
        self.calendar = calendar
        self.locale = locale
        self.selectedDate = selectedDate
        self.displayedMonth = calendar.startOfMonth(for: selectedDate)
    }

    var titleWeekdayText: String {
        selectedDate.formatted(
            .dateTime
                .weekday(.abbreviated)
                .locale(Locale(identifier: "en_US"))
        )
    }

    var monthText: String {
        selectedDate.formatted(
            .dateTime
                .month(.wide)
                .locale(Locale(identifier: "en_US"))
        )
    }

    var yearText: String {
        selectedDate.formatted(
            .dateTime
                .year()
                .locale(Locale(identifier: "en_US"))
        )
    }

    var koreanMonthTitle: String {
        selectedDate.formatted(
            .dateTime
                .year()
                .month(.wide)
                .locale(locale)
        )
    }

    var visibleDays: [CalendarDayModel] {
        let selectedWeekdayIndex = calendar.component(.weekday, from: selectedDate)
        let startOfWeek = calendar.date(
            byAdding: .day,
            value: 1 - selectedWeekdayIndex,
            to: calendar.startOfDay(for: selectedDate)
        ) ?? selectedDate

        return (0..<7).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: startOfWeek) else {
                return nil
            }

            return CalendarDayModel(
                id: calendar.startOfDay(for: date),
                date: date,
                dayNumber: calendar.component(.day, from: date),
                weekdayText: weekdayText(for: date),
                isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                isToday: calendar.isDateInToday(date),
                isSunday: calendar.component(.weekday, from: date) == 1,
                isInDisplayedMonth: calendar.isDate(date, equalTo: displayedMonth, toGranularity: .month)
            )
        }
    }

    func selectDate(_ date: Date) {
        selectedDate = date
    }

    func moveToPreviousMonth() {
        moveDisplayedMonth(by: -1)
    }

    func moveToNextMonth() {
        moveDisplayedMonth(by: 1)
    }

    private func moveDisplayedMonth(by value: Int) {
        guard let newMonth = calendar.date(byAdding: .month, value: value, to: displayedMonth) else {
            return
        }

        displayedMonth = calendar.startOfMonth(for: newMonth)
        selectedDate = displayedMonth
    }

    private func weekdayText(for date: Date) -> String {
        switch calendar.component(.weekday, from: date) {
        case 1:
            return "일"
        case 2:
            return "월"
        case 3:
            return "화"
        case 4:
            return "수"
        case 5:
            return "목"
        case 6:
            return "금"
        case 7:
            return "토"
        default:
            return ""
        }
    }
}

private extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        let components = dateComponents([.year, .month], from: date)
        return self.date(from: components) ?? startOfDay(for: date)
    }
}
