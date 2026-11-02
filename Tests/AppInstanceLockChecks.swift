import Foundation
import MeterCore

func checkAppInstanceLock() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = directory.appendingPathComponent("nested/instance.lock")
    var first = try AppInstanceLock.acquire(at: url)
    check(first != nil, "first app instance acquires the process lock")
    let second = try AppInstanceLock.acquire(at: url)
    check(second == nil, "another instance cannot acquire the same lock")
    first = nil
    let replacement = try AppInstanceLock.acquire(at: url)
    check(replacement != nil, "a new instance can start after the old instance exits")
    check(FileManager.default.fileExists(atPath: url.path), "the lock file remains in place to avoid inode races")
    withExtendedLifetime(replacement) {}
}
