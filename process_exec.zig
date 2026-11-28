const std = @import("std");
const linux = std.os.linux;

pub fn main() !void {
    const pid = linux.getpid();
    std.debug.print("[Before execve] PID: {}\n", .{pid});

    var remaining = linux.timespec{
        .sec = 10,
        .nsec = 0,
    };

    _ = linux.nanosleep(&remaining, null);

    // int execve(
    // const char *path,
    // char *const _Nullable argv[],
    // char *const _Nullable envp[]
    // );

    const path: [*:0]const u8 = "/bin/sh";

    const argv = [_:null]?[*:0]const u8{
        path,
        "-c",
        "echo \"[After execve] PID: $$\"; sleep 60; echo Finished",
    };

    const envp = [_:null]?[*:0]const u8{
        "PATH=/usr/bin:/bin",
    };

    const result = linux.execve(path, &argv, &envp);

    const errno = std.posix.errno(result);
    if (errno != .SUCCESS) {
        std.debug.print("Exec failed: {s}\n", .{@tagName(errno)});
        return error.ExecFailed;
    }
}
