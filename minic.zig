const std = @import("std");
const linux = std.os.linux;

fn runProcess(
    path: [*:0]const u8,
    argv: [*:null]const ?[*:0]const u8,
    envp: [*:null]const ?[*:0]const u8,
) !u8 {
    const fork_result = linux.fork();
    const fork_errno = std.posix.errno(fork_result);
    if (fork_errno != .SUCCESS) {
        return error.ForkFailed;
    }

    if (fork_result == 0) {
        const exec_result = linux.execve(path, argv, envp);
        const exec_errno = std.posix.errno(exec_result);

        std.debug.print("execve failed: {s}\n", .{@tagName(exec_errno)});

        linux.exit_group(127);
    } else {
        const child_pid: linux.pid_t = @intCast(fork_result);
        var status: u32 = 0;

        const wait_result = linux.waitpid(
            child_pid,
            &status,
            0,
        );
        const wait_errno = std.posix.errno(wait_result);
        if (wait_errno != .SUCCESS) {
            return error.WaitpidFailed;
        }

        if (linux.W.IFEXITED(status)) {
            return @intCast(linux.W.EXITSTATUS(status));
        } else if (linux.W.IFSIGNALED(status)) {
            return @intCast(128 + @intFromEnum(linux.W.TERMSIG(status)));
        }
    }

    return error.UnexpectedWaitStatus;
}

pub fn main(init: std.process.Init) !u8 {
    const allocator = init.arena.allocator();
    const args = try init.minimal.args.toSlice(allocator);
    const argc = args.len;
    const envp = [_:null]?[*:0]const u8{
        "PATH=/usr/bin:/bin",
    };

    // メモ
    // u8: バイト
    // const u8: 読み取り専用のバイト
    // [*:0]const u8: 0終端文字列へのポインタ
    // ?[*:0]const u8: null許容の文字列ポインタ
    // [*:null]const ?[*:0]const u8: null終端のポインタ列へのポインタ

    if (argc < 3) {
        std.debug.print(
            "Usage: minic <subcommand> <command> [args...]\n",
            .{},
        );
        return 1;
    }

    const subcommand = args[1];
    const command = args[2];
    const command_args = args[2..];

    if (!std.mem.eql(u8, subcommand, "run")) {
        std.debug.print("Accepted subcommand: run\n", .{});
        return 1;
    }

    const argv = try allocator.allocSentinel(
        ?[*:0]const u8,
        command_args.len,
        null,
    );

    for (command_args, 0..) |arg, i| {
        argv[i] = arg.ptr;
    }

    // std.debug.print("Subcommand: {s}\n", .{subcommand});
    // std.debug.print("Command: {s}\n", .{command});
    // std.debug.print("Command args: {any}\n", .{command_args});
    // std.debug.print("Argv: {any}\n", .{argv});
    // std.debug.print("Argv sentinel: {any}\n", .{argv[argv.len]});

    return try runProcess(command.ptr, argv.ptr, &envp);
}
