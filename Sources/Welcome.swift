// The first thing a new person sees. Stow looks at no folder until they
// continue, so macOS asks for access when they know why.

import SwiftUI

struct WelcomeView: View {
    let start: () -> Void

    var body: some View {
        VStack(spacing: Token.space5) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 96, height: 96).accessibilityHidden(true)
            Text("Welcome to Stow").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: Token.space4) {
                line("folder", "Sorts loose files into folders", "Stow looks at the files on your Desktop and chooses a folder for each one.")
                line("hand.raised", "Nothing moves until you say so", "A dry run shows the result first. You can put every file back later.")
                line("lock", "Your files stay on this Mac", "Apple's on-device model reads them. No account, no tracking, and nothing is sent anywhere.")
            }
            .frame(width: 380)
            VStack(spacing: Token.space2) {
                Button("Continue", action: start)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.extraLarge)
                    .keyboardShortcut(.defaultAction)
                Text("macOS will ask if Stow may use your Desktop folder.").font(.subheadline).foregroundStyle(Token.muted)
            }
            .padding(.top, Token.space2)
        }
        .padding(Token.space5)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Token.ground)
    }

    private func line(_ symbol: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: Token.space3) {
            Image(systemName: symbol).font(.title2).foregroundStyle(.tint).frame(width: 32).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(text).foregroundStyle(Token.muted).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
