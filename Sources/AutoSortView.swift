// The auto-sort settings of the place in the window.

import SwiftUI

extension Place {
    // What VoiceOver reads after the name of the toolbar button.
    var autoSortState: String {
        switch autoSort {
        case .off: "Off"
        case .onArrival: "On"
        case .scheduled: schedule.title()
        }
    }

    var autoSortHelp: String {
        switch autoSort {
        case .off: "Stow suggests a folder for each new file in the menu bar, and waits for you."
        case .onArrival: "Stow moves a new file when nothing has changed it for 10 minutes. Files it is unsure about wait in the menu bar."
        case .scheduled: "If your Mac is asleep or Stow is closed, it sorts when it can. Files it is unsure about wait in the menu bar."
        }
    }
}

struct AutoSortView: View {
    let places: Places
    let id: String
    private var place: Place? { places.all.first { $0.id == id } }

    var body: some View {
        if let place {
            Form {
                Section {
                    Picker("Auto-sort \(place.name)", selection: Binding(get: { place.autoSort }, set: { new in places.change(id) { $0.set(new) } })) {
                        Text("Off").tag(AutoSort.off)
                        Text("When a file arrives").tag(AutoSort.onArrival)
                        Text("On a schedule").tag(AutoSort.scheduled)
                    }
                    if place.autoSort == .scheduled {
                        Picker("Repeat", selection: schedule(\.weekday, place)) {
                            Text("Every day").tag(Int?.none)
                            ForEach(weekdays, id: \.self) { Text(Calendar.current.standaloneWeekdaySymbols[$0 - 1]).tag(Int?.some($0)) }
                        }
                        DatePicker("Time", selection: time(place), displayedComponents: .hourAndMinute)
                        Toggle("Include older files", isOn: Binding(get: { place.includesOlder }, set: { new in places.change(id) { $0.set(includesOlder: new) } }))
                            .help("Also sorts files that were there before you turned this on. Files you left stay.")
                    }
                } footer: {
                    Note(place.autoSortHelp)
                }
                if place.autoSort != .off, !LoginItem.isOn {
                    Section {
                        Button("Open Settings…") { NSApp.sendAction(#selector(AppDelegate.openSettings), to: nil, from: nil) }
                    } footer: {
                        Note("Auto-sort works only while Stow is open. In Settings, Stow can open by itself when you log in.")
                    }
                }
            }
            .formStyle(.grouped)
            .frame(width: 360)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    // The week starts where your calendar starts it.
    private var weekdays: [Int] { (0..<7).map { (Calendar.current.firstWeekday - 1 + $0) % 7 + 1 } }

    private func schedule<Value>(_ part: WritableKeyPath<Schedule, Value>, _ place: Place) -> Binding<Value> {
        Binding(get: { place.schedule[keyPath: part] }, set: { new in
            var schedule = place.schedule
            schedule[keyPath: part] = new
            places.change(id) { $0.set(schedule) }
        })
    }

    private func time(_ place: Place) -> Binding<Date> {
        Binding(get: {
            Calendar.current.date(bySettingHour: place.schedule.hour, minute: place.schedule.minute, second: 0, of: Date()) ?? Date()
        }, set: { new in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: new)
            var schedule = place.schedule
            schedule.hour = parts.hour ?? 18
            schedule.minute = parts.minute ?? 0
            places.change(id) { $0.set(schedule) }
        })
    }
}
