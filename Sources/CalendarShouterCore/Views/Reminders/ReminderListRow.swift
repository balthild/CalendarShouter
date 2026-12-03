import SwiftUI

/// One reminder in a panel's list, shared by every panel that lists reminders.
struct ReminderListRow: View {
	let fire: ReminderFire
	let date: KeyPath<ReminderFire, Date>

	var body: some View {
		HStack(alignment: .top, spacing: 8) {
			Circle()
				.fill(Color(rgb: fire.event.calendar.color))
				.frame(width: 7, height: 7)
				.padding(.top, 5)

			VStack(alignment: .leading, spacing: 2) {
				Text(fire.event.displayTitle)
					.font(.system(size: 13, weight: .semibold))
					.fixedSize(horizontal: false, vertical: true)

				detailRow(icon: "calendar", text: fire.event.calendar.title)
				detailRow(icon: "clock", text: formattedDate)
			}
		}
	}

	private func detailRow(icon: String, text: String) -> some View {
		HStack(alignment: .firstTextBaseline, spacing: 5) {
			Image(systemName: icon)
				.font(.system(size: 11))
				.frame(width: 12)

			Text(text)
				.font(.system(size: 11))
		}
		.foregroundStyle(.secondary)
	}

	private var formattedDate: String {
		fire[keyPath: date].formatted(.dateTime.month(.abbreviated).day().hour().minute())
	}
}
