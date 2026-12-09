const std = @import("std");

pub fn build(b: *std.Build) !void {
    const dayOpt = b.option(u8, "day", "Select AOC day") orelse {
        std.log.err("Missing day parameter: `-Dday=<day>`", .{});
        std.process.exit(1);
    };
    try addDayArtifact(b, dayOpt);
}

fn addDayArtifact(b: *std.Build, day: u8) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const dayStr = try std.fmt.allocPrint(b.graph.arena, "{d:0>2}", .{day});
    const filePath = try std.fmt.allocPrint(b.graph.arena, "{s}{c}main.zig", .{
        dayStr, std.Io.Dir.path.sep });

    const exe = b.addExecutable(.{
        .name = dayStr,
        .root_module = b.createModule(.{
            .root_source_file = b.path(filePath),  
            .target = target,
            .optimize = optimize,
        }),
    });

    b.installArtifact(exe);

    const runCmd = b.addRunArtifact(exe);
    runCmd.step.dependOn(b.getInstallStep());
    runCmd.addPassthruArgs();
    runCmd.setCwd(b.path(dayStr));
    const runStep = b.step("run", "Run Advent of Code solution");
    runStep.dependOn(&runCmd.step);

    const testCmd = b.addRunArtifact(b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path(filePath),  
            .target = target,
            .optimize = optimize,
        }),
    }));
    const testStep = b.step("test", "Run unit test from Solution file");
    testStep.dependOn(&testCmd.step);
}
