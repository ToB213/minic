const std = @import("std");
const linux = std.os.linux;

fn sleep(sec: i64) !void {
    const req = linux.timespec{
        .sec = sec,
        .nsec = 0,
    };
    const result = linux.nanosleep(&req, null);
    const errno = std.posix.errno(result);
    if (errno != .SUCCESS) {
        std.debug.print("nanosleep failed: {}\n", .{errno});
        return error.SleepFailed;
    }
}

pub fn main() !void {
    const fork_result = linux.fork();
    const fork_errno = std.posix.errno(fork_result);
    if (fork_errno != .SUCCESS) {
        std.debug.print("Fork failed: {}\n", .{fork_errno});
        return error.ForkFailed;
    }

    if (fork_result == 0) {
        std.debug.print("[Child] PID: {}\n", .{linux.getpid()});

        std.debug.print("[Child] Sleeping for 60 seconds...\n", .{});
        try sleep(60);
    } else {
        const child_pid: linux.pid_t = @intCast(fork_result);
        std.debug.print("[Parent] PID: {}, Child PID: {}\n", .{ linux.getpid(), child_pid });

        std.debug.print("[Parent] Sleeping for 5 seconds...\n", .{});
        try sleep(5);

        std.debug.print("[Parent] Sending SIGTERM to child process...\n", .{});
        const kill_result = linux.kill(child_pid, linux.SIG.TERM);
        const kill_errno = std.posix.errno(kill_result);
        if (kill_errno != .SUCCESS) {
            std.debug.print("Failed to send SIGTERM: {}\n", .{kill_errno});
            return error.KillFailed;
        }

        std.debug.print("[Parent] Waiting for child process to terminate...\n", .{});
        var status: u32 = 0;
        const wait_result = linux.waitpid(child_pid, &status, 0);
        const wait_errno = std.posix.errno(wait_result);
        if (wait_errno != .SUCCESS) {
            std.debug.print("Failed to wait for child process: {}\n", .{wait_errno});
            return error.WaitFailed;
        }

        if (linux.W.IFEXITED(status)) {
            std.debug.print("[Parent] Child exited normally with exit code: {}\n", .{linux.W.EXITSTATUS(status)});
        } else if (linux.W.IFSIGNALED(status)) {
            std.debug.print("[Parent] Child was terminated by signal: {}\n", .{linux.W.TERMSIG(status)});
        } else {
            std.debug.print("[Parent] Child terminated with unknown status.\n", .{});
        }
    }
}
