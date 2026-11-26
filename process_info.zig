const std = @import("std");
const linux = std.os.linux;

pub fn main() !void {
    const pid = linux.getpid();
    const ppid = linux.getppid();

    std.debug.print("PID: {d}\n", .{pid});
    std.debug.print("PPID: {d}\n", .{ppid});
}
