const std = @import("std");
const linux = std.os.linux;

pub fn main() !void {
    var value: i32 = 100;

    const pid = linux.getpid();

    std.debug.print("[Before fork] PID: {d}\n", .{pid});

    const result = linux.fork();

    if (std.posix.errno(result) != .SUCCESS) {
        std.debug.print("Fork failed\n", .{});
        return;
    }

    if (result == 0) {
        // Child process
        value = 200;
        std.debug.print("[Child] PID: {d}, PPID: {d}, Value: {d}\n", .{ linux.getpid(), linux.getppid(), value });
    } else {
        // Parent process
        std.debug.print("[Parent] PID: {d}, Child PID: {d}, Value = {d}\n", .{ linux.getpid(), result, value });
    }
}
