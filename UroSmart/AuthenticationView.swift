import SwiftUI

struct ContentView: View {
    @State private var showSignUp = false
    @State private var isLoggedIn = false
    
    var body: some View {
        NavigationStack {
            if isLoggedIn {
                DashboardView(isLoggedIn: $isLoggedIn)  // Pass the binding
            } else if showSignUp {
                SignUpView(showSignUp: $showSignUp, isLoggedIn: $isLoggedIn)
            } else {
                LoginView(showSignUp: $showSignUp, isLoggedIn: $isLoggedIn)
            }
        }
    }
}

