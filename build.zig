const std = @import("std");

pub fn build(b: *std.Build) !void {
    const day = b.option(u8, "day", "Advent of code day") orelse {
        std.log.err("Missing parameter: `zig build -Dday=<day>`", .{});
        std.process.exit(1);
        return;
    };

    var buf1: [2]u8 = undefined;
    const dayStr = try std.mem.print(&buf1, "{d:0>2}", .{day});

    var buf2: [16]u8 = undefined;
    const srcPath = try std.mem.print(&buf2, "{s}{c}main.zig", .{dayStr, std.fs.path.sep});

    const exe = b.addExecutable(.{
        .name=dayStr,
        .root_module=b.createModule(.{
            .root_source_file = b.path(srcPath),
            .target = b.standardTargetOptions(.{}),
            .optimize = b.standardOptimizeOption(.{}),
        }),
    });

    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    run_cmd.addPassthruArgs();
    run_cmd.setCwd(b.path(dayStr));

    const run_step = b.step("run", "Run Advent of Code solution");
    run_step.dependOn(&run_cmd.step);
}
