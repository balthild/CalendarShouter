import SwiftUI

/// The contents of the panel listing the reminders that are due soonest.
///
/// The list is read-only: it exists to show what is coming, not to act on it.
struct UpcomingRemindersView: View {
	let fires: [ReminderFire]
	let onClose: @MainActor () -> Void

	var body: some View {
		VStack(alignment: .leading, spacing: 0) {
			header
			if fires.isEmpty {
				emptyState
			} else {
				list
			}
			Divider()
			actions
		}
		.frame(width: UpcomingRemindersWindowController.panelWidth)
	}

	private var header: some View {
		Text(localizable: .upcomingReminders)
			.font(.title3.weight(.semibold))
			.frame(maxWidth: .infinity, alignment: .leading)
			.padding(.horizontal, 20)
			.padding(.top, 20)
			.padding(.bottom, 14)
	}

	private var emptyState: some View {
		Text(localizable: .noUpcomingReminders)
			.font(.callout)
			.foregroundStyle(.secondary)
			.frame(maxWidth: .infinity, alignment: .leading)
			.padding(.horizontal, 20)
			.padding(.bottom, 18)
	}

	private var list: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: 12) {
				ForEach(fires) { fire in
					// The fire time, not the event's own time: one event can carry several
					// alarms, and the event's time would make those rows look alike.
					ReminderListRow(fire: fire, date: \.fireDate)
				}
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			.padding(.horizontal, 20)
		}
		.frame(maxHeight: 400)
		.padding(.bottom, 18)
	}

	private var actions: some View {
		HStack(spacing: 12) {
			Spacer(minLength: 0)

			Button(action: onClose) {
				Text(localizable: .ok).frame(minWidth: 50)
			}
			.keyboardShortcut(.defaultAction)
		}
		.padding(.horizontal, 20)
		.padding(.vertical, 16)
	}
}
