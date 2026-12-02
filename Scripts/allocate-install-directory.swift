// Called by app_install_staging.py to allocate native destination-volume staging.
// This is a Foundation-only installer utility, not an app build. — GPT-6.1 Sol
import Foundation

guard CommandLine.arguments.count == 2 else { exit(64) }
let manager = FileManager.default
let destination = URL(fileURLWithPath: CommandLine.arguments[1])
let appropriate = manager.fileExists(atPath: destination.path)
    ? destination : destination.deletingLastPathComponent()
do {
    let directory = try manager.url(for: .itemReplacementDirectory, in: .userDomainMask,
                                    appropriateFor: appropriate, create: true)
    print(directory.path)
} catch {
    fputs("Native replacement directory unavailable: \(error.localizedDescription)\n", stderr)
    exit(1)
}
