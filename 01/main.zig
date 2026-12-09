const std = @import("std");

const ProblemType = enum { MostCommon, LeastCommon };

fn solve(alloc: std.mem.Allocator, r: *std.Io.Reader, ptype: ProblemType) !u32 {
    var hm: std.array_hash_map.Auto(u32, u32) = .empty;
    defer hm.deinit(alloc);

    while (try r.takeDelimiter('\n')) |line| {
        const numStr = std.mem.trim(u8, line, " \n\r");
        const num = try std.fmt.parseInt(u32, numStr, 10);
        const entry = try hm.getOrPutValue(alloc, num, 0);
        entry.value_ptr.* += 1;
    }

    const MapSorter = struct {
        values: []u32,
        ordering: ProblemType,

        pub fn lessThan(ctx: @This(), a_index: usize, b_index: usize) bool {
            return switch (ctx.ordering) {
                .LeastCommon => ctx.values[a_index] < ctx.values[b_index],
                .MostCommon => ctx.values[a_index] > ctx.values[b_index],
            };
        }
    };

    hm.sortUnstable(MapSorter{.values = hm.values(), .ordering = ptype});
    var result: u32 = 1;
    for (hm.keys()[0..3]) |k| {
        result *= k;
    }

    return result;
}

pub fn main(init: std.process.Init) !u8 {
    const ptype: ProblemType = blk: {
        var iter = init.minimal.args.iterate();
        _ = iter.skip(); // skip binary name
        const arg = iter.next() orelse "";
        if (std.mem.eql(u8, arg, "least")) {
            break :blk .LeastCommon;
        } else if (std.mem.eql(u8, arg, "most")) {
            break :blk .MostCommon;
        } else {
            const stderr = std.Io.File.stderr();
            try stderr.writeStreamingAll(init.io, "Usage: solution <most/least>\n");
            return 1;
        }
    };

    var rbuf: [4096]u8 = undefined;
    var reader = std.Io.File.stdin().reader(init.io, &rbuf);
    const result = try solve(init.gpa, &reader.interface, ptype);

    const resultStr = try std.fmt.bufPrint(&rbuf, "{d}\n", .{result});
    try std.Io.File.stdout().writeStreamingAll(init.io, resultStr);
    return 0;
}

test "Sample problem" {
    const q = 
        \\57
        \\57
        \\55
        \\57
        \\76
        \\78
        \\57
        \\45
        \\43
        \\78
        \\43
        \\76
        \\43
        \\78
        \\57
        \\45
        \\57
        \\76
        \\43
        \\43
        \\76
    ;

    const alloc = std.testing.allocator;

    var r1: std.Io.Reader = .fixed(q);
    try std.testing.expectEqual(186276, try solve(alloc, &r1, .MostCommon));

    var r2: std.Io.Reader = .fixed(q);
    try std.testing.expectEqual(193050, try solve(alloc, &r2, .LeastCommon));
}
