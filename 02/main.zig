const std = @import("std");

fn pos(char: u8) u8 {
    return switch (char) {
        'r' => 0,
        'o' => 1, 
        'y' => 2, 
        'g' => 3, 
        'b' => 4, 
        'v' => 5,
        else => unreachable,
    };
}

/// Given an instruction set, travels along and 
/// returns the distance in O(N).
fn distance(instruction: []const u8) u32 {
    var result: u32 = 0;
    var curr_pos: u8 = 0;
    for (instruction) |char| {
        const next_pos = pos(char);
        result += 
            if (curr_pos < next_pos) next_pos - curr_pos 
            else 6 - (curr_pos - next_pos);
        curr_pos = next_pos;
    }
    return result;
}

/// Helper to output to stdout
fn print(io: std.Io, comptime fmt: []const u8, args: anytype) !void {
    var rbuf: [1024]u8 = undefined;
    var writer = std.Io.File.stdout().writerStreaming(io, &rbuf);
    const stdout = &writer.interface;
    try stdout.print(fmt, args);
    try stdout.flush();
}

/// Returns a caller owned slice of rearrange instructions 
/// optimizing the distance.
fn rearrange(gpa: std.mem.Allocator, instructions: []const u8) ![]const u8 {
    const optimized = try gpa.alloc(u8, instructions.len);
    std.mem.copyForwards(u8, optimized, instructions);    

    const sortColors = struct {
        fn sortFn(_: void, c1: u8, c2: u8) bool {
            const p1 = if (pos(c1) == 0) 6 else pos(c1);
            const p2 = if (pos(c2) == 0) 6 else pos(c2);
            return p1 > p2;
        }
    }.sortFn;

    std.mem.sortUnstable(u8, optimized, {}, sortColors);
    return optimized;
}

pub fn main(init: std.process.Init) !void {
    // Read all file contents into memory
    var rbuf: [1024]u8 = undefined;
    var reader = std.Io.File.stdin().reader(init.io, &rbuf);
    const stdin = &reader.interface;
    const data_raw = try stdin.allocRemaining(init.gpa, .unlimited);
    defer init.gpa.free(data_raw);

    // Trim whitespace
    const instructions = std.mem.trimEnd(u8, data_raw, "\r\n ");

    // Solving and output for part 1
    const initial_distance = distance(instructions);
    try print(init.io, "Original instructions: {s}\n", .{instructions});
    try print(init.io, "Current program's distance: {d}\n", .{initial_distance});

    // Solving for rearranging and max distance
    const optimized_instructions = try rearrange(init.gpa, instructions);
    defer init.gpa.free(optimized_instructions);
    const optimized_distance = distance(optimized_instructions);
    try print(init.io, "Optimized instructions: {s}\n", .{optimized_instructions});
    try print(init.io, "Optimized program's distance: {d}\n", .{optimized_distance});
}
