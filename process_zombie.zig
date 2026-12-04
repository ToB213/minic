const std = @import("std");
const linux = std.os.linux;

fn sleep(seconds: i64) void {
    const req = linux.timespec{
        .sec = seconds,
        .nsec = 0,
    };
    _ = linux.nanosleep(&req, null);
}

pub fn main() !void {
    const fork_result = linux.fork();
    const fork_errno = std.posix.errno(fork_result);
    if (fork_errno != .SUCCESS) {
        std.debug.print("Fork failed: {}\n", .{fork_errno});
        return error.ForkFailed;
    }

    if (fork_result == 0) {
        // Child process
        const pid = linux.getpid();
        std.debug.print("[Child] PID: {}\n", .{pid});

        linux.exit_group(42);
    } else {
        // Parent process
        const child_pid: linux.pid_t = @intCast(fork_result);
        std.debug.print("[Parent] PID: {}, Child PID: {}\n", .{ linux.getpid(), child_pid });

        std.debug.print("[Parent] Sleeping before waitpid...\n", .{});
        sleep(30);

        var status: u32 = 0;
        const wait_result = linux.waitpid(child_pid, &status, 0);
        const wait_errno = std.posix.errno(wait_result);
        if (wait_errno != .SUCCESS) {
            std.debug.print("waitpid failed: {}\n", .{wait_errno});
            return error.WaitpidFailed;
        }

        std.debug.print("[Parent] Reaped PID: {}\n", .{wait_result});

        if (linux.W.IFEXITED(status)) {
            std.debug.print("[Parent] Exit code: {}\n", .{linux.W.EXITSTATUS(status)});
        } else if (linux.W.IFSIGNALED(status)) {
            std.debug.print("[Parent] Terminated by signal: {}\n", .{linux.W.TERMSIG(status)});
        }

        std.debug.print("[Parent] Sleeping after waitpid...", .{});
        sleep(10);
    }
}
