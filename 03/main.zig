const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const rotated: bool = blk: {
        var iter = init.minimal.args.iterate();  
        _ = iter.skip(); // Skip bin name
        const arg = iter.next();
        if (arg == null) break :blk false;
        if (std.mem.eql(u8, arg.?, "-r")) break :blk true; 
        try std.Io.File.stderr().writeStreamingAll(init.io, "Usage `./solution [-r]`");
        return;
    };

    const allocator = init.arena.allocator();

    var rbuf: [4096]u8 = undefined;
    var reader = std.Io.File.stdin().reader(init.io, &rbuf);
    const stdin = &reader.interface;

    const raw = try stdin.allocRemaining(allocator, .unlimited);
    const forest = try parseForest(allocator, raw);
    const squares = if (!rotated) countSquares(forest.items) else countSquaresRotated(forest.items);

    var writer = std.Io.File.stdout().writer(init.io, &rbuf);
    const stdout = &writer.interface;
    try stdout.print("{}\n", .{squares});
    try stdout.flush();
}

/// Converts newline seperated string into rows of strings backed by 
/// a caller managed ArrayList.
fn parseForest(allocator: std.mem.Allocator, raw: []const u8) !std.ArrayList([]const u8) {
    var forest: std.ArrayList([]const u8) = .empty;
    var iter = std.mem.splitScalar(u8, raw, '\n');
    while (iter.next()) |row| {
        const line = std.mem.trim(u8, row, " \r\n");
        if (line.len == 0) break;
        try forest.append(allocator, line);
    }

    if (iter.next()) |_| return error.EmptyLine;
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
