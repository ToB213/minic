const std = @import("std");
const linux = std.os.linux;

pub fn main() !void {
    // ToDo: fork
    const fork_result = linux.fork();

    const errno = std.posix.errno(fork_result);
    if (errno != .SUCCESS) {
        std.debug.print("Fork failed: {s}\n", .{@tagName(errno)});
        return error.ForkFailed;
    }

    if (fork_result == 0) {
        // Child process
        std.debug.print("[Child] PID: {}\n", .{linux.getpid()});
        // wait 5s
        std.debug.print("[Child] Sleeping for 5 seconds...\n", .{});
        const req = linux.timespec{ .sec = 5, .nsec = 0 };
        var rem: linux.timespec = undefined;
        _ = linux.nanosleep(&req, &rem);

        std.debug.print("[Child] Exiting with code 42\n", .{});
        linux.exit_group(42);
    } else {
        // Parent process
        const child_pid: linux.pid_t = @intCast(fork_result);
        std.debug.print("[Parent] PID: {}, Child PID: {}\n", .{ linux.getpid(), child_pid });
        std.debug.print("[Parent] Waiting for child...\n", .{});

        var status: u32 = 0;
        const result = linux.waitpid(
            child_pid,
            &status,
            0,
        );

        const wait_errno = std.posix.errno(result);
        if (wait_errno != .SUCCESS) {
            std.debug.print("Wait failed: {s}\n", .{@tagName(wait_errno)});
            return error.WaitFailed;
        }

        std.debug.print("[Parent] Reaped PID: {}\n", .{result});
        std.debug.print("[Parent] Child exited with status: {}\n", .{status});
        std.debug.print("[Parent] Child exited with raw status: 0x{x}\n", .{status});

        if (linux.W.IFEXITED(status)) {
            std.debug.print(
                "[Parent] Exit code: {}\n",
                .{linux.W.EXITSTATUS(status)},
            );
        } else if (linux.W.IFSIGNALED(status)) {
            std.debug.print(
                "[Parent] Terminated by signal: {}\n",
                .{linux.W.TERMSIG(status)},
            );
        }
    }
}
