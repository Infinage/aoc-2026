const std = @import("std");

fn cost(char: u8) u8 {
    const colors = [_]u8 {'r', 'o', 'y', 'g', 'b', 'v'}; 
    const pos = std.mem.findScalarPos(u8, &colors, 0, char) orelse unreachable;
    return @intCast(pos);
}

fn distance(instructions: []const u8) u32 {
    var result: u32 = 0;

    var prev: u8 = 'r';
    for (instructions) |curr| {
        const c1 = cost(prev);
        const c2 = cost(curr);
        result += if (c2 > c1) c2 - c1 else 6 - (c1 - c2);
        prev = curr;
    }

    return result;
}

/// rearrange sorts the slice in place to produce the best distance
fn rearrange(unoptimized: []u8) void {
    std.mem.sortUnstable(u8, unoptimized, {}, struct {
        fn sort(_: void, c1: u8, c2: u8) bool {
            const cost1 = if (cost(c1) == 0) 6 else cost(c1);
            const cost2 = if (cost(c2) == 0) 6 else cost(c2);
            return cost1 > cost2;
        }
    }.sort);
}

pub fn main(init: std.process.Init) !void {
    var buf: [4096]u8 = undefined;

    // Read input to memory
    var reader = std.Io.File.stdin().reader(init.io, &buf);    
    const input = try reader.interface.allocRemaining(init.gpa, .unlimited);
    defer init.gpa.free(input);

    // mem.trim returns []const u8, but underlying struct is []u8
    // By retaining []u8, we can sort in place :)
    const instructions: []u8 = @constCast(std.mem.trim(u8, input, " \r\n"));

    var writer = std.Io.File.stdout().writer(init.io, &buf);
    const stdout = &writer.interface;

    const unoptimized = distance(instructions);
    try stdout.print("Current Program's distance: {}\n", .{unoptimized});
    try stdout.flush();

    rearrange(instructions);
    const optimized = distance(instructions);
    try stdout.print("Optimized program's distance: {}\n", .{optimized});
    try stdout.flush();
}

test "Sample Problems" {
    const TestCase = struct {
        input: []const u8,
        optimize: bool,
        expected: u32,
    };

    const tests = [_]TestCase {
        .{.input = "obbvb", .optimize = false, .expected = 16},
        .{.input = "roygbv", .optimize = false, .expected = 11},
        .{.input = "vbgyor", .optimize = false, .expected = 30},
        .{.input = "vvvvvv", .optimize = false, .expected = 35},

        .{.input = "rybryb", .optimize = true, .expected = 32},
        .{.input = "vrvbvg", .optimize = true, .expected = 33},
        .{.input = "groovyyoyo", .optimize = true, .expected = 55},
        .{.input = "roygbvroygbvroygbv", .optimize = true, .expected = 103},
    };

    const alloc = std.testing.allocator;

    for (tests) |t| {
        const input = try alloc.dupe(u8, t.input);
        defer alloc.free(input);
        if (t.optimize) rearrange(input);
        try std.testing.expectEqual(t.expected, distance(input));
    }
}
