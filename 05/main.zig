const std = @import("std");

fn compute(alloc: std.mem.Allocator, init: u16, instr: []const u8) 
    error{DigitOverflow}!u16 {

    // Ensure that all inputs lie within range
    if (init > 9999) return error.DigitOverflow;

    // [bksp] -> remove the rightmost digit
    if (std.mem.eql(u8, instr, "[bksp]")) {
        return init / 10; 
    }

    // [oct] -> convert to octal equivalent
    else if (std.mem.eql(u8, instr, "[oct]")) {
        const octStr = std.fmt.allocPrint(alloc, "{o}", .{init}) catch @panic("OOM");
        defer alloc.free(octStr);
        return if (octStr.len > 4) error.DigitOverflow 
            else std.fmt.parseInt(u16, octStr, 10) catch unreachable;
    }

    // [A->B] -> replace all "A" with "B"
    else if (instr.len == 6 and std.mem.eql(u8, instr[2..4], "->")) {
        const intStr = std.fmt.allocPrint(alloc, "{}", .{init}) 
            catch @panic("OOM");
        defer alloc.free(intStr);

        const left = [1]u8{instr[1]};
        const right = [1]u8{instr[4]};
        const resStr = std.mem.replaceOwned(u8, alloc, intStr, &left, &right) 
            catch @panic("OOM");
        defer alloc.free(resStr);

        return std.fmt.parseInt(u16, resStr, 10) catch unreachable;
    }

    // [/A] -> divide by A and round down
    else if (instr.len == 4 and instr[1] == '/') {
        const divisor = instr[2] - '0';
        std.debug.assert(divisor > 0 and divisor <= 9);
        return init / divisor;
    }

    // [*A] -> multiply with A
    else if (instr.len == 4 and instr[1] == '*') {
        const multiplicand = instr[2] - '0';
        std.debug.assert(multiplicand >= 0 and multiplicand <= 9);
        const result = std.math.mulWide(u16, init, multiplicand);
        return if (result > 9999) error.DigitOverflow else @intCast(result);
    }

    // [A] -> insert A to the right
    else if (instr.len == 3 and std.ascii.isDigit(instr[1])) {
        const digit = instr[1] - '0';
        std.debug.assert(digit >= 0 and digit <= 9);
        const result: u32 = (@as(u32, init) * 10) + digit;
        return if (result > 9999) error.DigitOverflow else @intCast(result);
    }

    else { unreachable; }
}

/// When depth is -1, provides solution for part 2. Otherwise assumes maxdepth as input
fn findCombinations(alloc: std.mem.Allocator, init: u16, instrSet: []const []const u8, 
    distinct: *std.AutoHashMapUnmanaged(u16, void), depth: isize) void
{
    const putResult = distinct.getOrPut(alloc, init) catch @panic("OOM");
    if (depth == 0 or (depth == -1 and putResult.found_existing)) return;

    for (instrSet) |instr| {
        const pressed = compute(alloc, init, instr) catch continue;
        if (pressed > 9999) continue;
        const nextDepth = if (depth == -1) -1 else depth - 1;
        findCombinations(alloc, pressed, instrSet, distinct, nextDepth);
    }
}

fn solve(alloc: std.mem.Allocator, instructions: []const []const u8, depth: isize) u32 {
    var hm = std.AutoHashMapUnmanaged(u16, void).empty;
    defer hm.deinit(alloc);
    findCombinations(alloc, 0, instructions, &hm, depth);

    var result: u32 = 0;
    var iter = hm.keyIterator();
    while (iter.next()) |val| result += @intCast(val.*);
    return result;
}

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;

    const depth: isize = blk: {
        var iter = init.minimal.args.iterate();
        _ = iter.skip();
        break :blk std.fmt.parseInt(i8, iter.next() orelse "3", 10) catch {
            try std.Io.File.stderr().writeStreamingAll(init.io, 
                "Usage: ./solution [<depth>]");
            return;
        };
    };

    // We need all inputs at once to work on them
    var instructions: std.ArrayList([]const u8) = .empty;
    defer {
        for (instructions.items) |instr| alloc.free(instr);
        instructions.deinit(alloc);
    }

    // Parse inputs into instructions
    {
        var rbuf: [256]u8 = undefined;
        var reader = std.Io.File.stdin().reader(init.io, &rbuf);
        while (try reader.interface.takeDelimiter(' ')) |instruction| {
            const trimmed = std.mem.trim(u8, instruction, " \r\n");
            const owned = try alloc.dupe(u8, trimmed);
            try instructions.append(alloc, owned);
        }
    }

    const result = solve(alloc, instructions.items, depth);
    const resStr = try alloc.print("{d}\n", .{result});
    defer alloc.free(resStr);
    try std.Io.File.stdout().writeStreamingAll(init.io, resStr);
}

test "Validate calculate works as expected" {
    const alloc = std.testing.allocator;
    try std.testing.expectEqual(3, try compute(alloc, 0, "[3]"));
    try std.testing.expectEqual(33, try compute(alloc, 3, "[3]"));

    try std.testing.expectEqual(0, try compute(alloc, 0, "[*3]"));
    try std.testing.expectEqual(39, try compute(alloc, 13, "[*3]"));

    try std.testing.expectEqual(16, try compute(alloc, 118, "[/7]"));
    try std.testing.expectEqual(2, try compute(alloc, 16, "[/7]"));

    try std.testing.expectEqual(808, try compute(alloc, 101, "[1->8]"));
    try std.testing.expectEqual(8, try compute(alloc, 0, "[0->8]"));

    try std.testing.expectEqual(173, try compute(alloc, 123, "[oct]"));
    try std.testing.expectEqual(255, try compute(alloc, 173, "[oct]"));

    try std.testing.expectEqual(0, try compute(alloc, 1, "[bksp]"));
    try std.testing.expectEqual(2, try compute(alloc, 26, "[bksp]"));
    try std.testing.expectEqual(0, try compute(alloc, 2, "[bksp]"));
    try std.testing.expectEqual(0, try compute(alloc, 0, "[bksp]"));
}

test "Sample inputs" {
    const buildInstructions = struct {
        /// Count number of tokens the input string would be split into
        fn count(raw: []const u8) usize {
            return std.mem.countScalar(u8, raw, ' ') + 1;
        }

        /// Parse raw string of instructions into slice of instructions
        fn func(raw: []const u8) [count(raw)][]const u8 {
            const size = count(raw);
            var result: [size][]const u8 = undefined;
            var iter = std.mem.splitScalar(u8, raw, ' ');
            var idx = 0;
            while (iter.next()) |instr|: (idx += 1) result[idx] = instr; 
            return result;
        }
    }.func;

    const alloc = std.testing.allocator;
    const raw = "[9] [*9] [/2] [1->9] [oct] [bksp]";
    const instructions = comptime buildInstructions(raw);
    try std.testing.expectEqual(4268, solve(alloc, &instructions, 3));
    try std.testing.expectEqual(35332647, solve(alloc, &instructions, -1));
}
