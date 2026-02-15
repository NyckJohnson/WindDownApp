import SwiftUI
import CoreData

struct ContentView: View {
    @StateObject private var routineManager = RoutineManager.shared
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var showingSettings = false
    @State private var showingAllRoutinesEdit = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("Wind Down")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Spacer()
                    
                    Button(action: { showingSettings = true }) {
                        Image(systemName: "gear")
                            .imageScale(.large)
                    }
                    .buttonStyle(.plain)
                }
                .padding()
                
                Divider()
                
                // Content - switch between active and inactive states
                if routineManager.isRoutineActive {
                    if showingAllRoutinesEdit {
                        AllRoutinesEditView(showingAllRoutinesEdit: $showingAllRoutinesEdit)
                    } else {
                        ActiveRoutineView(showingAllRoutinesEdit: $showingAllRoutinesEdit)
                    }
                } else {
                    RoutineListView()
                }
            }
        }
        .frame(width: showingAllRoutinesEdit ? 1000 : 400, 
               height: showingAllRoutinesEdit ? 650 : 600)
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, PersistenceController.shared.container.viewContext)
}
