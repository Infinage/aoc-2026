const std = @import("std");

/// Determines which iteration a given index is part of: O(1).
fn iteration(idx: u64) u64 {
    var start: u64 = std.math.sqrt(idx) + 1;
    return while ((start * (start + 1)) / 2 <= idx): (start += 1) {} else start;
}

/// Core function to recursively find the seeds number given a starting point
fn char(idx: u64, seed: []const u8) u8 {
    if (idx < seed.len) return seed[idx];
    const actualIdx = idx - seed.len;
    const iter = iteration(actualIdx);
    const nthFromStart = actualIdx - (iter * (iter - 1)) / 2;
    const nthFromEnd = iter - 1 - nthFromStart;
    return char(iter - 1 + nthFromEnd, seed);
}

pub fn main(init: std.process.Init) !void {
    var buf: [4096]u8 = undefined;

    const input: struct { seed: [10:0]u8, start: u16, length: u16 } = blk: {
        var reader = std.Io.File.stdin().reader(init.io, &buf);
        const stdin = &reader.interface;

        var seed: [10:0]u8 = @splat(0);
        var line = try stdin.takeDelimiter('\n') orelse unreachable;
        const seedStr = std.mem.cutPrefix(u8, line, "Seed: ").?;
        @memcpy(seed[0..seedStr.len], seedStr);

        line = try stdin.takeDelimiter('\n') orelse unreachable;
        const startStr = std.mem.cutPrefix(u8, line, "Password start: ").?;
        const start = try std.fmt.parseInt(u16, startStr, 10);

        line = try stdin.takeDelimiter('\n') orelse unreachable;
        const lenStr = std.mem.cutPrefix(u8, line, "Password length: ").?;
        const len = try std.fmt.parseInt(u16, lenStr, 10);

        break :blk .{.seed = seed, .start = start, .length = len};
    };

    var writer = std.Io.File.stdout().writer(init.io, &buf);
    const stdout = &writer.interface;
    defer stdout.flush() catch {};

    const jump: u64 = 100000000000000;
    const start = @as(u64, @intCast(input.start)) + jump;
    for (start..start+input.length) |idx| {
        try stdout.writeByte(char(idx, &input.seed));
    }
    try stdout.print("\n", .{});
}

test "Iteration check" {
    // Input index, expected iteration count
    const testCases = [_]struct { u64, u64} {
        .{ 0, 1}, .{ 1, 2}, .{ 2, 2}, .{ 3, 3}, .{ 4, 3}, 
        .{ 5, 3}, .{ 6, 4}, .{ 7, 4}, .{ 8, 4}, .{ 9, 4}, 
        .{10, 5}, .{11, 5}, .{12, 5}, .{13, 5}, .{14, 5}, 
        .{15, 6}, .{16, 6}, .{17, 6}, .{18, 6}, .{ 19,6}, 
        .{20, 6}, .{21, 7}, .{22, 7},
    };

    for (testCases) |tt| {
        try std.testing.expectEqual(tt.@"1", iteration(tt.@"0"));
    }
}

test "Char check" {
    const seed = "abcde";
    const expected = "abcdeacbedccaedebcaecdebcaaccdebcdeaccdebbe" ++
        "deaccdeacbedeaccdceacbedeacc";
    for (expected, 0..) |ch, idx| {
        try std.testing.expectEqual(ch, char(idx, seed));
    }
}
