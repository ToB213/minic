const std = @import("std");
const linux = std.os.linux;

fn sleep(sec: i64) !void {
    const req = linux.timespec{
        .sec = sec,
        .nsec = 0,
    };
    var rem: linux.timespec = undefined;
    const result = linux.nanosleep(&req, &rem);
    const errno = std.posix.errno(result);
    if (errno != .SUCCESS) {
        return error.SleepFailed;
    }
}

pub fn main() !void {
    var pid = linux.getpid();
    std.debug.print("[Before unshare] {}\n", .{pid});

    const flag = linux.CLONE.NEWPID | linux.CLONE.NEWUTS;
    const unshare_result = linux.unshare(flag);
    const unshare_errno = std.posix.errno(unshare_result);
    if (unshare_errno != .SUCCESS) {
        return error.UnshareFailed;
    }

    pid = linux.getpid();
    std.debug.print("[After unshare] {}\n", .{pid});

    const fork_result = linux.fork();
    const fork_errno = std.posix.errno(fork_result);
    if (fork_errno != .SUCCESS) {
        std.debug.print("fork failed {}\n", .{fork_errno});
        return error.ForkFailed;
    }

    if (fork_result == 0) {
        // Child process
        std.debug.print("[Child process]PID: {} PPID: {}\n", .{ linux.getpid(), linux.getppid() });
        try sleep(60);
        linux.exit_group(0);
    } else {
        // Parent process
        const child_pid: linux.pid_t = @intCast(fork_result);
        std.debug.print("[Parent process]PID: {} Child PID: {}\n", .{ linux.getpid(), child_pid });

        var status: u32 = undefined;
        const wait_result = linux.waitpid(child_pid, &status, 0);
        const wait_errno = std.posix.errno(wait_result);
        if (wait_errno != .SUCCESS) {
            return error.WaitpidFailed;
        }

        if (linux.W.IFEXITED(status)) {
            std.debug.print("[Parent] Child exited with code: {}\n", .{linux.W.EXITSTATUS(status)});
            return;
        } else if (linux.W.IFSIGNALED(status)) {
            std.debug.print("[Parent] Child terminated by signal: {}\n", .{linux.W.TERMSIG(status)});
            return;
        }

        return error.UnknownChildStatus;
    }
}
