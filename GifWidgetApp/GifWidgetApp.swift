import SwiftUI
import WidgetKit

@main
struct GifWidgetApp: App {
    init() {
        SampleGifGenerator.seedDefaultGifsIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    WidgetCenter.shared.reloadAllTimelines()
                }
        }
    }
}
