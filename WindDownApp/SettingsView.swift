import SwiftUI
import CoreData

struct SettingsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    Text("Routine settings are now configured per-routine. Edit each routine to set its scheduled time and preferences.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } header: {
                    Text("How It Works")
                }
                
                Section {
                    Text("Multiple routines can be created, each with its own scheduled time. Only one routine runs at a time. If a routine runs late, the next routine waits.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } header: {
                    Text("Multi-Routine Behavior")
                }
                
                Section {
                    Text("System Sounds")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("Alarm sounds are customizable per card and use macOS system sounds (Sosumi, Glass, Basso, etc.)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } header: {
                    Text("Sounds")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .frame(width: 400, height: 400)
    }
}

#Preview {
    SettingsView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
