import Foundation
import IOKit

@MainActor
final class TrackpadHotplug {
    private final class Handler {
        let action: @MainActor () -> Void
        init(_ action: @escaping @MainActor () -> Void) { self.action = action }
    }

    private let handler: Handler
    private let port: IONotificationPortRef?
    private var iterators: [io_iterator_t] = []

    init(onChange: @escaping @MainActor () -> Void) {
        handler = Handler(onChange)
        port = IONotificationPortCreate(kIOMainPortDefault)
        guard let port else { return }
        IONotificationPortSetDispatchQueue(port, .main)
        let callback: IOServiceMatchingCallback = { context, iterator in
            TrackpadHotplug.exhaust(iterator)
            guard let context else { return }
            let handler = Unmanaged<Handler>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { handler.action() }
        }
        let context = Unmanaged.passUnretained(handler).toOpaque()
        for event in [kIOFirstMatchNotification, kIOTerminatedNotification] {
            var iterator: io_iterator_t = 0
            let result = IOServiceAddMatchingNotification(
                port, event, IOServiceMatching("AppleMultitouchDevice"), callback, context, &iterator
            )
            guard result == KERN_SUCCESS else { continue }
            Self.exhaust(iterator)
            iterators.append(iterator)
        }
    }

    deinit {
        iterators.forEach { IOObjectRelease($0) }
        if let port { IONotificationPortDestroy(port) }
    }

    private nonisolated static func exhaust(_ iterator: io_iterator_t) {
        while case let service = IOIteratorNext(iterator), service != 0 { IOObjectRelease(service) }
    }
}
