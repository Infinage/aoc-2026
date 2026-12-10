const std = @import("std");

/// Tries to see if the the barcode can fit in an instruction 
/// set that is exactly length characters long.
fn check(alloc: std.mem.Allocator, barcode: []const u8, length: usize) bool {
    var charset: []u8 = alloc.alloc(u8, length) catch @panic("OOM");
    defer alloc.free(charset);
    for (charset) |*char| char.* = '?';

    for (barcode, 0..) |code, idx| {
        const char = &charset[idx % length];
        if (code == '?' or code == char.*) continue;
        if (char.* == '?') { char.* = code; }
        else { return false; }
    }

    return true;
}

/// Tries to determine the smallest instruction set 
/// that could recover the barcode - O(N)
fn search(alloc: std.mem.Allocator, barcode: []const u8) usize {
    return for (1..barcode.len + 1) |size| {
        if (check(alloc, barcode, size)) break size;
    } else 0;
}

pub fn main(init: std.process.Init) !void {
    var buf: [4096]u8 = undefined;
    var reader = std.Io.File.stdin().reader(init.io, &buf); 
    const stdin = &reader.interface;

    var strBuilder: std.Io.Writer.Allocating = .init(init.gpa);
    defer strBuilder.deinit();

    var result1: usize = 0;
    while (try stdin.takeDelimiter('\n')) |line| {
        if (line.len == 0) break;
        const best = search(init.gpa, line);
        result1 += best;
        try strBuilder.writer.print("{s}", .{line});
    }

    var writer = std.Io.File.stdout().writer(init.io, &buf);

    try writer.interface.print("Part 1 => {}\n", .{result1});
    try writer.flush();

    const joined = try strBuilder.toOwnedSlice();
    defer init.gpa.free(joined);
    try writer.interface.print("Part 2 => {}\n", .{search(init.gpa, joined)});
    try writer.flush();
}

test "Sample Inputs" {
    const alloc = std.testing.allocator;
    try std.testing.expectEqual(3, search(alloc, "rgbrgbrgbr"));
    try std.testing.expectEqual(2, search(alloc, "?rv"));
    try std.testing.expectEqual(5, search(alloc, "o??v???y"));
    try std.testing.expectEqual(4, search(alloc, "??bg?v??"));
    try std.testing.expectEqual(1, search(alloc, "??b?????"));
    try std.testing.expectEqual(1, search(alloc, "rrr"));
    try std.testing.expectEqual(3, search(alloc, "rgb"));
    try std.testing.expectEqual(16, search(alloc, "rro???g?g?????r???????g???yy?v?o???vb?g???y??v?or????r?o????????r??v?r"));
}
