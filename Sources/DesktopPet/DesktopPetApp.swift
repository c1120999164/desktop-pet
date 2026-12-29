import AppKit

@main
enum DesktopPetApp {
    static var delegate: AppDelegate?

    static func main() {
        let app = NSApplication.shared
        let retained = AppDelegate()
        delegate = retained
        app.delegate = retained
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
