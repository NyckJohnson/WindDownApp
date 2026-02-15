import SwiftUI
import CoreData

struct ContentView: View {
    @StateObject private var routineManager = RoutineManager.shared
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var showingSettings = false
    @State private var showingAllRoutinesEdit = false
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(nsColor: .controlBackgroundColor),
                    Color(nsColor: .controlBackgroundColor).opacity(0.95)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Modern header
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: "moon.stars.fill")
                            .font(.title3)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.purple, .blue],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        
                        Text("Wind Down")
                            .font(.title2)
                            .fontWeight(.semibold)
                    }
                    
                    Spacer()
                    
                    // Status indicator when active
                    if routineManager.isRoutineActive, let routine = routineManager.currentRoutine {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 6, height: 6)
                            Text(routine.name)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    Button(action: { showingSettings = true }) {
                        Image(systemName: "gearshape.fill")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("Settings")
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                
                Divider()
                
                // Content - switch between active and inactive states
                if routineManager.isRoutineActive {
                    if showingAllRoutinesEdit {
                        AllRoutinesEditView(showingAllRoutinesEdit: $showingAllRoutinesEdit)
                    } else {
                        ActiveRoutineView(showingAllRoutinesEdit: $showingAllRoutinesEdit)
                    }
                } else {
                    // Show message since popover now shows the list
                    VStack(spacing: 12) {
                        Image(systemName: "moon.stars")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary)
                        Text("Use menu bar to manage routines")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .frame(width: showingAllRoutinesEdit ? 1000 : 280, 
               height: showingAllRoutinesEdit ? 650 : 400)
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
