import Charts
import SwiftUI

/// Minutes colored on each of the last seven days, today last, with the week's total and daily average.
struct ColoringWeekChart: View {
    let days: [(day: Date, seconds: TimeInterval)]

    private var totalMinutes: Double {
        (days.reduce(0) { $0 + $1.seconds } / 60).rounded(.down)
    }

    /// The average over the days with any coloring, so a week of a few long sessions doesn't look tiny.
    private var averageMinutes: Double {
        let colored = days.filter { $0.seconds >= 60 }
        guard !colored.isEmpty else { return 0 }
        return (colored.reduce(0) { $0 + $1.seconds } / Double(colored.count) / 60).rounded()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("This week")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(Duration.seconds(totalMinutes * 60), format: Self.durationFormat(for: totalMinutes))
                        .font(.title2.weight(.semibold))
                }
                Spacer()
                if averageMinutes > 0 {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Usual day")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(Duration.seconds(averageMinutes * 60), format: Self.durationFormat(for: averageMinutes))
                            .font(.title3.weight(.semibold))
                    }
                }
            }

            Chart(days, id: \.day) { entry in
                BarMark(
                    x: .value("Day", entry.day, unit: .day),
                    y: .value("Minutes", entry.seconds / 60)
                )
                .foregroundStyle(Calendar.current.isDateInToday(entry.day) ? Color.softOrange : Color.appLavender)
                .cornerRadius(5)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let minutes = value.as(Double.self) {
                            Text(Duration.seconds(minutes * 60), format: .units(allowed: [.minutes], width: .narrow))
                        }
                    }
                }
            }
            .frame(height: 150)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Coloring time this week")
            .accessibilityValue(accessibilitySummary)
        }
        .padding(.vertical, 6)
    }

    private static func durationFormat(for minutes: Double) -> Duration.UnitsFormatStyle {
        .units(allowed: minutes >= 60 ? [.hours, .minutes] : [.minutes], width: .abbreviated, zeroValueUnits: .show(length: 1))
    }

    /// "Monday 12 min, Tuesday 0 min, …" for VoiceOver, which can't see the bars.
    private var accessibilitySummary: String {
        days.map { entry in
            let minutes = (entry.seconds / 60).rounded(.down)
            let day = entry.day.formatted(.dateTime.weekday(.wide))
            let time = Duration.seconds(minutes * 60).formatted(.units(allowed: [.minutes], width: .abbreviated, zeroValueUnits: .show(length: 1)))
            return "\(day) \(time)"
        }
        .formatted(.list(type: .and, width: .narrow))
    }
}
