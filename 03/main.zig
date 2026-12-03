const std = @import("std");

pub fn main(init: std.process.Init) !void {
    var arena = std.heap.ArenaAllocator.init(init.gpa);
    defer arena.deinit();

    const allocator = arena.allocator();

    var arg_iter = init.minimal.args.iterate();
    _ = arg_iter.skip();

    const arg = arg_iter.next() orelse "";
    if (!std.mem.eql(u8, arg, "1") and !std.mem.eql(u8, arg, "2")) {
        try std.Io.File.stderr().writeStreamingAll(init.io, "Usage `./solution <1|2> < input.txt`");
        return;
    }

    var rbuf: [1024]u8 = undefined;
    var reader = std.Io.File.stdin().reader(init.io, &rbuf);
    const stdin = &reader.interface;

    const raw = try stdin.allocRemaining(allocator, .unlimited);
    const forest = try parseForest(allocator, raw);
    const squares = if (std.mem.eql(u8, arg, "1")) countSquares(forest.items) else countSquaresRotated(forest.items);

    var writer = std.Io.File.stdout().writer(init.io, &rbuf);
    const stdout = &writer.interface;
    try stdout.print("{}\n", .{squares});
    try stdout.flush();
}

/// Returns a caller mananged slice backed by ArrayList
fn parseForest(allocator: std.mem.Allocator, raw: []const u8) !std.ArrayList([]const u8) {
    var forest: std.ArrayList([]const u8) = .empty;
    var pos: usize = 0;
    for (raw, 0..) |char, idx| {
        if (char == '\n' or idx == raw.len - 1) {
            var line = if (idx == raw.len - 1) raw[pos..] else raw[pos..idx];
            line = std.mem.trimEnd(u8, line, " \r\n");
            try forest.append(allocator, line); 
            pos = idx + 1;
        }
    }
    return forest;
}

fn countSquares(forest: [][]const u8) u32 {
    if (forest.len == 0) return 0;

    const Count = struct {
        forest: [][]const u8,

        fn count(self: @This(), x: usize, y: usize) u32 {
            if (self.forest[x][y] == '.') return 0;
            const max_size = @min(self.forest.len - x - 1, self.forest[0].len - y - 1);

            var result: u32 = 0;
            return for (1..max_size+1) |size| {
                if (
                    self.forest[x+size][y] == '#' and 
                    self.forest[x][y+size] == '#' and 
                    self.forest[x+size][y+size] == '#'
                ) {
                   result += 1; 
                }
            } else result;
        } 
    };

    const c = Count{.forest = forest};
    var squares: u32 = 0;
    for (forest, 0..) |row, y| {
        for (0..row.len) |x| {
            squares += c.count(x, y);
        }
    } 

    return squares;
}

fn countSquaresRotated(forest: [][]const u8) u32 {
    if (forest.len == 0) return 0;

    const Count = struct {
        forest: [][]const u8,

        fn count(self: @This(), x: usize, y: usize, size: usize) u32 {
            var result: u32 = 0;
            return for (0..size) |shift| {
                if (self.forest[x+shift][y] == '#' and
                    self.forest[x+size][y+shift] == '#' and 
                    self.forest[x+size-shift][y+size] == '#' and
                    self.forest[x][y+size-shift] == '#') {
                    result += 1;
                }    
            } else result;
        }
    };

    const c = Count{.forest = forest};

    var result: u32 = 0;
    return for (forest, 0..) |row, y| {
        for (0..row.len) |x| {
            const max_size = @min(forest.len - x - 1, forest[0].len - y - 1);
            for (1..max_size+1) |size| {
                result += c.count(x, y, size);
            }
        }
    } else result;
}

test "AOC Day 3 - Part 1" {
    const TestCase = struct {
        raw: []const u8,
        expected: u32,
    };

    const test_cases = [_]TestCase {
        .{
            .expected = 1,
            .raw = 
                \\#...#
                \\.....
                \\.....
                \\.....
                \\#...#
        },  
        .{
            .expected = 1,
            .raw = 
                \\.#..#
                \\.....
                \\.....
                \\.#..#
                \\.....
        },  
        .{
            .expected = 1,
            .raw = 
                \\.....
                \\.....
                \\.##..
                \\.##..
                \\.....
        },  
        .{
            .expected = 1,
            .raw = 
                \\#.###
                \\.##.#
                \\##.##
                \\.#.#.
                \\.##.#
        },  
        .{
            .expected = 2,
            .raw = 
                \\#..#
                \\.##.
                \\.##.
                \\#..#
        },  
        .{
            .expected = 2,
            .raw = 
                \\#...#
                \\.....
                \\..#.#
                \\.....
                \\#.#.#
        },  
        .{
            .expected = 2,
            .raw = 
                \\#...#..
                \\.......
                \\..#...#
                \\.......
                \\#...#..
                \\.......
                \\..#...#
        },  
        .{
            .expected = 2,
            .raw = 
                \\.##..
                \\.##.#
                \\.....
                \\#.##.
                \\..##.
        },  
        .{
            .expected = 5,
            .raw = 
                \\#.#.#
                \\.....
                \\#.#.#
                \\.....
                \\#.#.#

        },  
        .{
            .expected = 30,
            .raw = 
                \\#####
                \\#####
                \\#####
                \\#####
                \\#####

        },  
    }; 

    const allocator = std.testing.allocator;
    for (test_cases) |test_case| {
        var forest = try parseForest(allocator, test_case.raw);
        defer forest.deinit(allocator);
        const squares = countSquares(forest.items);
        try std.testing.expectEqual(test_case.expected, squares);
    }
}

test "AOC Day 3 - Part 2" {
    const TestCase = struct {
        raw: []const u8,
        expected: u32,
    };

    const test_cases = [_]TestCase {
        .{
            .expected = 1,
            .raw = 
                \\#...#
                \\.....
                \\.....
                \\.....
                \\#...#
        },
        .{
            .expected = 1,
            .raw = 
                \\.#...
                \\....#
                \\.....
                \\#....
                \\...#.
        },
        .{
            .expected = 1,
            .raw = 
                \\..#..
                \\.....
                \\#...#
                \\.....
                \\..#..
        },
        .{
            .expected = 1,
            .raw = 
                \\....#..
                \\.......
                \\#......
                \\.......
                \\......#
                \\.......
                \\..#....
        },
        .{
            .expected = 6,
            .raw = 
                \\#..#..#
                \\.......
                \\.......
                \\#..#..#
                \\.......
                \\.......
                \\#..#..#
        },
        .{
            .expected = 6,
            .raw = 
                \\..#....
                \\....#..
                \\.#....#
                \\...#...
                \\#....#.
                \\..#....
                \\....#..
        },
        .{
            .expected = 5,
            .raw = 
                \\#.###
                \\.##.#
                \\##.##
                \\.#.#.
                \\.##.#
        },
        .{
            .expected = 196,
            .raw = 
                \\#######
                \\#######
                \\#######
                \\#######
                \\#######
                \\#######
                \\#######
        },
    };

    const allocator = std.testing.allocator;
    for (test_cases) |test_case| {
        var forest = try parseForest(allocator, test_case.raw);
        defer forest.deinit(allocator);
        const squares = countSquaresRotated(forest.items);
        try std.testing.expectEqual(test_case.expected, squares);
    }
}
