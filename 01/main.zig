const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const eql = std.mem.eql;

    var args_iter = init.minimal.args.iterate();
    const keyStr = if (args_iter.skip()) args_iter.next() else null;
    if (keyStr == null or (!eql(u8, keyStr.?, "min") and !eql(u8, keyStr.?, "max"))) {
        const msg = "Usage: solution <min/max>\n";
        try std.Io.File.stderr().writeStreamingAll(init.io, msg);
        return;
    }

    const file = try std.Io.Dir.cwd().openFile(init.io, "input.txt", .{});
    defer file.close(init.io);

    var rbuf: [10]u8 = undefined;
    var reader = file.reader(init.io, &rbuf);
    const input = &reader.interface;

    var counter: std.array_hash_map.Auto(u16, u8) = .empty;
    defer counter.deinit(init.gpa);

    while (true) {
        const line = try input.takeDelimiter('\n') orelse break;
        const val = try std.fmt.parseInt(u16, line, 10);
        const gop = try counter.getOrPutValue(init.gpa, val, 0);
        gop.value_ptr.* += 1;
    }

    const C = struct {
        keyStr: *const [3]u8,
        values: []u8,

        pub fn lessThan(ctx: @This(), a_index: usize, b_index: usize) bool {
            return 
                if (eql(u8, ctx.keyStr, "min")) ctx.values[a_index] < ctx.values[b_index]
                else ctx.values[a_index] > ctx.values[b_index];
        }
    };

    counter.sort(C{.keyStr = keyStr.?[0..3], .values = counter.values()});

    var iter = counter.iterator();
    var res: u32 = 1;
    var count: u2 = 0;
    while (count < 3) : (count += 1)  {
        res *= iter.next().?.key_ptr.*;
    }

    var buf: [256]u8 = undefined;
    var writer = std.Io.File.stdout().writer(init.io, &buf);
    try writer.interface.print("{}\n", .{res});
    try writer.flush();
}
