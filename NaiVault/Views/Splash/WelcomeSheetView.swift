import SwiftUI

struct WelcomeSheetView: View {
    let onContinue: () -> Void
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        Form {
            Section {
                VStack(spacing: 16) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.blue, .cyan],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    VStack(spacing: 8) {
                        Text("Welcome to NaiVault")
                            .font(.system(size: 32, weight: .bold, design: .rounded))

                        Text("Everything you need to keep your image vault tidy and private")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            }
            
            Section {
                welcomeItem(
                    symbol: "externaldrive.fill.badge.plus",
                    title: "Portable single-file vault",
                    detail: "Pack all your images in one vault file and move it anywhere"
                )
                welcomeItem(
                    symbol: "tag.fill",
                    title: "Auto-parse NovelAI tags",
                    detail: "Automatically parse and catalog tags so you can browse all images or filter per tag"
                )
                welcomeItem(
                    symbol: "square.grid.2x2.fill",
                    title: "Custom categories",
                    detail: "Create your own categories to group images exactly how you want"
                )
                welcomeItem(
                    symbol: "lock.fill",
                    title: "Encrypted by default",
                    detail: "Add a password if you like, to hide those \"naughty\" stash. Hey, we're not your mom :)"
                )
            }
            
            Section {
                HStack {
                    Spacer()
                    Button("Continue") {
                        onContinue()
                        dismissWindow(id: "welcome")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
                    Spacer()
                }
                .padding(.vertical, 10)
            }
        }
        .formStyle(.grouped)
        .frame(width: 600, height: 640)
    }

    @ViewBuilder
    private func welcomeItem(symbol: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(.blue)
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    WelcomeSheetView(onContinue: {})
}
